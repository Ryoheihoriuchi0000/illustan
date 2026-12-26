import Foundation
import Observation
import os
import StoreKit

/// Plus: what can be bought, and whether it is on. The App Store decides; the last answer is kept on the device,
/// so Plus is there from the first frame and without a connection.
@MainActor @Observable
final class PlusStore {
    static let monthly = "com.artemis.illustan.plus.monthly", yearly = "com.artemis.illustan.plus.yearly", lifetime = "com.artemis.illustan.plus.lifetime"
    private static let ids = [yearly, monthly, lifetime]
    private static let keep = UserDefaults.standard
    nonisolated static var saved: Bool {
        #if CHECK || DEBUG
        if let t = UserDefaults.standard.object(forKey: "plus.test") as? Bool { return t }
        #endif
        return UserDefaults.standard.bool(forKey: "plus.on")
    }
    /// The switch in the settings of the builds for TestFlight: Plus on or off without buying. A purchase or "restore" takes its place. Always nil in the App Store.
    private(set) var test: Bool?
    #if CHECK || DEBUG
    func setTest(_ on: Bool) { test = on; Self.keep.set(on, forKey: "plus.test"); study.setPlus(on) }
    private func endTest() { test = nil; Self.keep.removeObject(forKey: "plus.test") }
    #endif

    enum Bought { case done, cancelled, waiting, failed }

    private(set) var products: [String: Product] = [:]
    private(set) var loading = false
    private(set) var busy = false
    private(set) var owned = keep.string(forKey: "plus.id")

    @ObservationIgnored private let study: Study
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var updates: Task<Void, Never>?

    init(study: Study) {
        self.study = study
        #if CHECK || DEBUG
        test = Self.keep.object(forKey: "plus.test") as? Bool
        #endif
        // Renewals, refunds, purchases approved by a parent and purchases made on another device.
        updates = Task { [weak self] in
            for await r in Transaction.updates {
                if case .verified(let t) = r { await t.finish() }
                await self?.refresh()
            }
        }
    }

    var renews: Bool { owned != Self.lifetime }
    var planName: String { switch owned { case Self.monthly: "月額"; case Self.yearly: "年額"; case Self.lifetime: "買い切り"; default: "" } }

    func load() async {
        guard products.count < Self.ids.count, !loading else { return }
        loading = true
        defer { loading = false }
        if let p = try? await Product.products(for: Self.ids) { for x in p { products[x.id] = x } }
    }

    /// The price as a number, to divide or multiply. On iOS 27 StoreKit gave 3 for "¥3,600" (seen in the simulator),
    /// so the number counts only when it reads like the price that is shown; otherwise the shown price is read. nil: neither fits.
    func amount(_ id: String) -> Decimal? {
        guard let p = products[id] else { return nil }
        func digits(_ s: String) -> String { s.filter(\.isNumber) }
        let f = p.priceFormatStyle, shown = digits(p.displayPrice)
        return [p.price, try? Decimal(p.displayPrice, format: f)].compactMap { $0 }.first { digits(f.format($0)) == shown }
    }

    func buy(_ id: String) async -> Bought {
        guard let p = products[id], !busy else { return .failed }
        busy = true
        defer { busy = false }
        do {
            switch try await p.purchase() {
            case .success(let r):
                guard case .verified(let t) = r else { return .failed }
                #if CHECK || DEBUG
                endTest()
                #endif
                use(t)
                await t.finish()
                await refresh()
                return .done
            case .userCancelled: return .cancelled
            case .pending: return .waiting
            @unknown default: return .failed
            }
        } catch StoreKitError.userCancelled { return .cancelled } catch {
            Logger(subsystem: "com.artemis.illustan", category: "plus").error("buy \(id, privacy: .public): \(String(reflecting: error), privacy: .public)")
            return .failed
        }
    }

    /// nil when the user closed the sign-in; otherwise whether Plus is on.
    func restore() async -> Bool? {
        guard !busy else { return nil }
        busy = true
        defer { busy = false }
        do { try await AppStore.sync() } catch StoreKitError.userCancelled { return nil } catch {}
        #if CHECK || DEBUG
        if test != nil { endTest(); study.setPlus(Self.saved) }
        #endif
        await refresh()
        return study.plus
    }

    /// Asks which purchases count now. An older question never overwrites the answer to a newer one.
    func refresh() async {
        guard test == nil else { return }
        turn += 1
        let mine = turn
        var best: Transaction?
        for await r in Transaction.currentEntitlements {
            guard case .verified(let t) = r, Self.ids.contains(t.productID), t.revocationDate == nil else { continue }
            if let b = best, b.productID == Self.lifetime || (t.productID != Self.lifetime && (b.expirationDate ?? .distantPast) >= (t.expirationDate ?? .distantPast)) { continue }
            best = t
        }
        guard mine == turn else { return }
        if let best { use(best); return }
        guard Self.saved else { return }
        if let owned, case .verified(let t)? = await Transaction.latest(for: owned) {
            guard mine == turn else { return }
            if let gone = [t.revocationDate, t.expirationDate].compactMap({ $0 }).filter({ $0 <= .now }).min() { end(gone) }
            return
        }
        guard mine == turn else { return }
        // The App Store gave no record at all, as it can without a connection: Plus stays until the paid time is over, or 30 days.
        let limit = Self.keep.object(forKey: "plus.end") as? Date ?? (Self.keep.object(forKey: "plus.seen") as? Date ?? .distantPast).addingTimeInterval(30 * 86400)
        if limit <= .now { end(limit) }
    }

    private func use(_ t: Transaction) {
        Self.keep.set(true, forKey: "plus.on"); Self.keep.set(t.productID, forKey: "plus.id"); Self.keep.set(Date.now, forKey: "plus.seen")
        if let e = t.expirationDate { Self.keep.set(e, forKey: "plus.end") } else { Self.keep.removeObject(forKey: "plus.end") }
        if owned != t.productID { owned = t.productID }
        study.setPlus(true)
    }
    private func end(_ d: Date) {
        for k in ["plus.on", "plus.id", "plus.end", "plus.seen"] { Self.keep.removeObject(forKey: k) }
        owned = nil
        study.setPlus(false, ended: Study.dayNumber(d))
    }
}
