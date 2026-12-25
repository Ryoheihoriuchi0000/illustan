import SwiftUI

@main
struct IllustanApp: App {
    @State private var study: Study
    @State private var store: PlusStore
    @State private var ads: Ads
    init() {
        _ = Speech.shared
        let s = Study()
        _study = State(initialValue: s); _store = State(initialValue: PlusStore(study: s)); _ads = State(initialValue: Ads(study: s))
    }
    var body: some Scene {
        WindowGroup { RootView().environment(study).environment(store).environment(ads).preferredColorScheme(.light).tint(Color.ink) }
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
    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case 1: WordListView()
                case 2: RecordView()
                default: HomeView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            TabBar(tab: $tab)
            AdStrip()
        }
        .background(Color.white)
        .foregroundStyle(Color.ink)
        .dynamicTypeSize(.large)
        .overlay {
            if ads.cover {
                Text("illustan").font(.system(size: 34, weight: .heavy)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.white.ignoresSafeArea())
            }
        }
        // First of all the question about tracking; asked again whenever the app comes to the front without an answer.
        .task(id: phase) {
            if phase == .active { await ads.inFront() } else if phase == .background { ads.away() }
        }
        .onChange(of: study.plus) { if phase == .active { ads.startIfNeeded() } }
        #if DEBUG
        .overlay { if !probe.isEmpty { Text(probe).background(.white).accessibilityIdentifier("probe") } }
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
            } else { study.save() }
        }
    }
}

struct TabBar: View {
    @Binding var tab: Int
    private let items = [("house", "ホーム"), ("list.bullet", "単語一覧"), ("calendar", "記録")]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                Button { tab = i } label: {
                    VStack(spacing: 3) {
                        Image(systemName: items[i].0).font(.system(size: 22, weight: .bold)).frame(height: 26)
                        Text(items[i].1).font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(tab == i ? Color.ink : Color(white: 0.6))
                    .frame(maxWidth: .infinity).contentShape(Rectangle())
                }
                .accessibilityIdentifier("tab-\(i)").accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
        .buttonStyle(Touch(feel: .pick)).padding(.top, 9).padding(.bottom, 2)
        .background(Color.white)
        .overlay(alignment: .top) { Rectangle().fill(Color.ink).frame(height: 2).ignoresSafeArea(edges: .horizontal) }
    }
}
