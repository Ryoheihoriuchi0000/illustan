import AppTrackingTransparency
import GoogleMobileAds
import Observation
import UIKit

/// The strip at the bottom and the advertisement when the app is opened, both only without Plus.
///
/// Order at the start: the app is in front -> the question about tracking -> the advertisement kit. Nothing is waited for before
/// the question: not the purchases, not the network, and not the switch on the website, which only decides whether anything is shown. If the app was not in front, the question comes the next time it is.
@MainActor @Observable
final class Ads: NSObject {
    enum Unit {
        static let real = ["ca-app-pub-8966340827917305/3130136610", "ca-app-pub-8966340827917305/9269003707"]
        #if DEBUG  // Google's units for tests
        static let banner = "ca-app-pub-3940256099942544/2435281174", open = "ca-app-pub-3940256099942544/5575463023"
        #else
        static let banner = real[0], open = real[1]
        #endif
    }
    private static let every = 3                            // one in three times the app is opened
    private static let firstDay: TimeInterval = 24 * 3600   // none in the first 24 hours
    private static let life: TimeInterval = 4 * 3600        // a loaded one can be used for 4 hours
    private static let quiet: TimeInterval = 30             // coming back from an advertisement is not "opening the app"

    private(set) var started = false
    /// The app was just started and this is the time for an advertisement: its first screen waits for it, 3 seconds at most.
    private(set) var cover = false
    @ObservationIgnored private let study: Study
    @ObservationIgnored private let keep = UserDefaults.standard
    @ObservationIgnored private var starting = false
    @ObservationIgnored private var loading = false
    @ObservationIgnored private var showing = false
    @ObservationIgnored private var wasAway = false
    @ObservationIgnored private var ad: AppOpenAd?
    @ObservationIgnored private var loadedAt = Date.distantPast
    @ObservationIgnored private var closedAt = Date.distantPast
    private var early: Bool
    /// The switch in the settings of the builds for TestFlight. Always nil in the App Store. On: without the wait of the first day.
    private(set) var test: Bool?
    /// The website turns the advertisements on without an update of the app. Until then nobody sees one, and the page about Plus does not speak of them.
    var on: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.environment["ADS"] != nil { return test ?? true }
        #endif
        return test ?? Pictures.shared.ads
    }
    #if CHECK || DEBUG
    func setTest(_ on: Bool) {
        test = on; keep.set(on, forKey: "ads.test"); early = Self.isEarly
        if on { startIfNeeded(); load() } else { ad = nil; cover = false }
    }
    #endif

    init(study: Study) {
        self.study = study
        if keep.object(forKey: "ads.first") == nil { keep.set(Date.now, forKey: "ads.first") }
        early = Self.isEarly
        #if CHECK || DEBUG
        test = keep.object(forKey: "ads.test") as? Bool
        #endif
        super.init()
        if !study.plus, !early, on, Self.answered { count(); cover = due }
    }

    private static var answered: Bool { ATTrackingManager.trackingAuthorizationStatus != .notDetermined }
    private static var isEarly: Bool {
        #if CHECK || DEBUG
        if UserDefaults.standard.bool(forKey: "ads.test") { return false }
        #endif
        #if DEBUG  // the UI test does not wait a day
        if ProcessInfo.processInfo.environment["ADS"] != nil { return false }
        #endif
        return Date.now.timeIntervalSince(UserDefaults.standard.object(forKey: "ads.first") as? Date ?? .now) < firstDay
    }
    var canShow: Bool { started && !study.plus && !early && on }

    private var opens: Int { get { keep.integer(forKey: "ads.opens") } set { keep.set(newValue, forKey: "ads.opens") } }
    private func count() { opens = min(opens + 1, Self.every) }
    private var due: Bool { opens >= Self.every }

    // MARK: the app comes to the front
    func away() { wasAway = true }

    /// Runs in a task that ends when the app leaves the front, so the question is never asked behind another screen.
    func inFront() async {
        early = Self.isEarly
        // A slow start can swallow the question, so it is asked until there is an answer. Leaving the front ends the task.
        while !Self.answered {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            if UIApplication.shared.applicationState == .active { _ = await ATTrackingManager.requestTrackingAuthorization() }
        }
        startIfNeeded()
        if wasAway {
            wasAway = false
            if canShow, Date.now.timeIntervalSince(closedAt) > Self.quiet { count(); if due { present() } }
        }
        load()
        guard cover, !showing else { return }
        var patience: TimeInterval = 3
        #if DEBUG  // the machine of the UI test is slow; what is looked at is the advertisement itself
        if ProcessInfo.processInfo.environment["ADS"] == "1" { patience = 30 }
        #endif
        let end = Date.now.addingTimeInterval(patience)
        while cover, !showing, Date.now < end, !Task.isCancelled { load(); if present() { return }; try? await Task.sleep(for: .milliseconds(100)) }
        if !showing { cover = false }  // it did not come in time: the app opens, and the next time is for it
    }
    func startIfNeeded() {
        guard !started, !starting, !study.plus, Self.answered else { return }
        starting = true
        Task {
            _ = await MobileAds.shared.start()
            starting = false; started = true
            load()
        }
    }

    // MARK: when the app is opened
    private func load() {
        if Date.now.timeIntervalSince(loadedAt) > Self.life { ad = nil }
        guard canShow, ad == nil, !loading else { return }
        loading = true
        Task {
            defer { loading = false }
            if let a = try? await AppOpenAd.load(with: Unit.open, request: Request()), canShow { a.fullScreenContentDelegate = self; ad = a; loadedAt = .now }
        }
    }
    /// Only on the plain screens of the app: never over a question, a sheet or the purchase screen.
    @discardableResult private func present() -> Bool {
        guard canShow, let ad, let root = Self.root, root.presentedViewController == nil else { return false }
        self.ad = nil; opens = 0; showing = true
        ad.present(from: root)
        return true
    }
    private func closed() { showing = false; cover = false; closedAt = .now; load() }
    static var root: UIViewController? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow }?.rootViewController
    }

    #if DEBUG
    /// Which of the two units is the strip: asks Google for each of them as the kind that opens with the app.
    func probe() async -> String {
        while !started { try? await Task.sleep(for: .milliseconds(200)) }
        var o: [String] = []
        for u in Unit.real {
            do { _ = try await AppOpenAd.load(with: u, request: Request()); o.append(u.suffix(4) + " open: loaded") } catch { o.append(u.suffix(4) + " open: \((error as NSError).code) \(error.localizedDescription)") }
        }
        return o.joined(separator: " / ")
    }
    #endif
}

extension Ads: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { Task { @MainActor in self.closed() } }
    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { Task { @MainActor in self.closed() } }
}
