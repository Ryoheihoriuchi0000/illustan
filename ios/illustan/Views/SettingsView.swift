import SwiftUI

struct SettingsView: View {
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var plan = false
    @State private var accent = false
    @State private var erase = false
    @State private var manage = false
    @State private var user: Bool?  // the page of the account: signed in or not
    @Environment(Account.self) private var account
    #if CHECK || DEBUG
    @State private var check = false
    @State private var checking = false
    @Environment(Ads.self) private var ads
    #endif
    @Environment(PlusStore.self) private var store
    @AppStorage(Hello.key) private var hello = ""
    @State private var naming = false
    @AppStorage(Look.key) private var look = 0
    private let site = "https://ryoheihoriuchi0000.github.io/roze-"

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "設定") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("close") }
            ScrollView {
                VStack(spacing: 0) {
                    if Account.on { Button { withAnimation(.snappy) { user = account.uid != nil } } label: { row("アカウント", name, soft: true) }.accessibilityIdentifier("account") }
                    Button { naming = true } label: { row("名前", hello) }.accessibilityIdentifier("name-row")
                    Toggle("出題時に音声を再生", isOn: Binding(get: { study.s.sound }, set: { study.setSound($0); Haptic.pick.play() })).tint(Color.knob).frame(height: 56).line()
                    Button { plan = true } label: { row("1日の単語数", "\(study.perDay)語") }
                    Button { accent = true } label: { row("アクセントカラー", dot: true) }.accessibilityIdentifier("accent")
                    Menu {
                        Picker("外観モード", selection: $look) { ForEach(Look.allCases, id: \.rawValue) { Text($0.name).tag($0.rawValue) } }
                    } label: { row("外観モード", (Look(rawValue: look) ?? .system).name) }.accessibilityIdentifier("look")
                    if study.plus { Button { manage = true } label: { row("Plusプラン", store.planName) }.disabled(!store.renews) }
                    Link(destination: URL(string: site + "terms.html")!) { row("利用規約") }
                    Link(destination: URL(string: site + "privacy.html")!) { row("プライバシーポリシー") }
                    Link(destination: URL(string: site + "credits.html")!) { row("出典とライセンス") }
                    Button { erase = true } label: { row("学習の記録を削除") }.buttonStyle(Touch(feel: .warn))
                    #if CHECK || DEBUG
                    if check { Toggle("広告を表示", isOn: Binding(get: { ads.test != false }, set: { ads.setTest($0); Haptic.pick.play() })).tint(Color.knob).frame(height: 56).line().accessibilityIdentifier("ads-on") }
                    if check { Toggle("Plusを有効", isOn: Binding(get: { study.plus }, set: { store.setTest($0); Haptic.pick.play() })).tint(Color.knob).frame(height: 56).line().accessibilityIdentifier("plus-test") }
                    if check { Button { checking = true } label: { row("絵の確認", "\(Checks.shared.words.count + Checks.shared.cores.count)") }.accessibilityIdentifier("check") }
                    #endif
                    Text("TOEIC、TOEFL、TOEFL iBT は ETS の登録商標です。英検® は、公益財団法人 日本英語検定協会の登録商標です。IELTS は共同所有者（British Council、IDP IELTS、Cambridge University Press & Assessment）の登録商標です。このアプリは、これらの団体の承認や推奨を受けたものではありません。")
                        .font(.system(size: 12)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 20)
                }
                .buttonStyle(Touch()).font(.system(size: 16, weight: .bold)).padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .accessibilityHidden(user != nil)
        .overlay { if let user { AccountView(signedIn: user) { withAnimation(.snappy) { self.user = nil } }.transition(.move(edge: .trailing)).zIndex(1) } }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .fullScreenCover(isPresented: $naming) { NameView(back: { naming = false }) { naming = false } }
        .fullScreenCover(isPresented: $plan) { BooksView(plan: true) }
        .fullScreenCover(isPresented: $accent) { AccentView() }
        #if CHECK || DEBUG
        .task { check = await Checks.allowed() }
        .fullScreenCover(isPresented: $checking) { CheckView() }
        #endif
        .manageSubscriptionsSheet(isPresented: $manage)
        .confirmationDialog("学習の記録を削除しますか？", isPresented: $erase, titleVisibility: .visible) {
            Button("削除", role: .destructive) { study.eraseAll(); Haptic.erase.play() }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        } message: { Text("覚えた単語、星、カレンダーの記録がすべて削除されます。" + (account.uid == nil ? "" : "同じアカウントのほかの端末の記録も削除されます。") + "元に戻せません。") }
    }
    private var name: String { account.uid == nil ? "未ログイン" : account.email ?? "Apple アカウント" }
    private func row(_ t: String, _ v: String = "", dot: Bool = false, soft: Bool = false) -> some View {
        HStack { Text(t); Spacer(minLength: 16); Text(v).fontWeight(soft ? .medium : .bold).foregroundStyle(soft ? Color.sub : Color.ink).lineLimit(1).truncationMode(.middle); if dot { Circle().fill(Color.sun).overlay { Circle().strokeBorder(Color.ink, lineWidth: 2.5) }.frame(width: 26, height: 26).accessibilityLabel(Theme.shared.tone.name) }; Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)) }
            .foregroundStyle(Color.ink).frame(height: 56).contentShape(Rectangle()).line()
    }
}

extension View {
    func line() -> some View { overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) } }
}
