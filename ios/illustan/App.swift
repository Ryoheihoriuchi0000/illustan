import SwiftUI

@main
struct IllustanApp: App {
    @State private var study: Study
    @State private var store: PlusStore
    @State private var ads: Ads
    @State private var account: Account
    init() {
        _ = Speech.shared
        #if DEBUG
        if ProcessInfo.processInfo.environment["FRESH"] != nil {  // the test plays a new phone
            try? FileManager.default.removeItem(at: Study.folder.appending(path: "progress.json"))
            UserDefaults.standard.removeObject(forKey: "sync.owner")
        }
        #endif
        let s = Study()
        _account = State(initialValue: Account(study: s))
        _study = State(initialValue: s); _store = State(initialValue: PlusStore(study: s)); _ads = State(initialValue: Ads(study: s))
    }
    var body: some Scene {
        WindowGroup { RootView().environment(study).environment(store).environment(ads).environment(account).tint(Color.ink) }
    }
}

struct RootView: View {
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @Environment(Ads.self) private var ads
    @Environment(\.scenePhase) private var phase
    #if DEBUG
    @State private var probe = ""
    @State private var one: Word?
    #endif
    @State private var tab = 0
    @AppStorage("intro.seen") private var seen = false
    @AppStorage(Hello.key) private var name = ""
    @AppStorage(Look.key) private var look = 0
    var body: some View {
        TabView(selection: $tab) {
            Tab("ホーム", systemImage: "house", value: 0) { page(HomeView()) }
            Tab("コア", systemImage: "smallcircle.filled.circle", value: 3) { page(CoreListView(), ads: false) }
            Tab("単語一覧", systemImage: "list.bullet", value: 1) { page(WordListView()) }
            Tab("記録", systemImage: "calendar", value: 2) { page(RecordView()) }
        }
        .tint(Color.glow)
        .onChange(of: Theme.shared.tone, initial: true) { TabLook.apply() }
        .onChange(of: tab) { Haptic.pick.play() }
        .onChange(of: look, initial: true) { (Look(rawValue: look) ?? .system).apply() }
        .background(Color.paper)
        .foregroundStyle(Color.ink)
        .accessibilityHidden(!seen || name.isEmpty)
        .overlay { if seen, name.isEmpty { NameView {}.transition(.opacity) } }.animation(.default, value: name.isEmpty)
        .overlay { if !seen { IntroView { withAnimation { seen = true } }.transition(.opacity) } }
        .dynamicTypeSize(.large)
        .overlay {
            if ads.cover {
                Text(AppInfo.name).font(.system(size: 34, weight: .heavy)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper.ignoresSafeArea())
            }
        }
        // First of all the question about tracking; asked again whenever the app comes to the front without an answer.
        .task(id: phase) {
            if phase == .active { await ads.inFront() } else if phase == .background { ads.away() }
        }
        .onChange(of: ads.canShow) { if !ads.canShow { AdStrip.drop() } }
        .onChange(of: study.plus) { if phase == .active { ads.startIfNeeded() } }
        #if DEBUG
        .overlay { if !probe.isEmpty { Text(probe).background(Color.paper).accessibilityIdentifier("probe") } }
        // The page of one word, for the pictures on the App Store.
        .sheet(item: $one) { WordSheet(word: $0) }
        .task { one = ProcessInfo.processInfo.environment["CARD"].flatMap { Library.shared.word($0) } }
        .task { if ProcessInfo.processInfo.environment["ADS"] == "probe" { probe = await ads.probe() } }
        #endif
        .onChange(of: phase, initial: true) { _, p in
            if p == .active {
                study.refreshDay()
                Task { await store.refresh() }
                Task { await Pictures.shared.refresh() }
                if Account.on { Sync.shared.back() }
            } else { study.save(); if p == .background, Account.on { Sync.shared.leave() } }
        }
    }
    /// The accent color is for the chosen tab only, not for what is inside. The advertisement stands right above the tab bar, which stays where every iPhone has it. コア has none: the button of its questions is there.
    private func page(_ v: some View, ads: Bool = true) -> some View {
        VStack(spacing: 0) { v.frame(maxWidth: .infinity, maxHeight: .infinity); if ads { AdStrip() } }.background(Color.paper).tint(Color.ink)
    }
}
