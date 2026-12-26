import SwiftUI

/// The icon of the app and the name the user has chosen.
struct Hello: View {
    /// The name stays on this phone: it is not part of the record that goes to the account.
    static let key = "user.name"
    let name: String
    var big = false
    var body: some View {
        let z: CGFloat = big ? 56 : 36, shape = RoundedRectangle(cornerRadius: z * 0.225, style: .continuous)
        HStack(spacing: big ? 14 : 10) {
            Image("mark").resizable().frame(width: z, height: z).background(Color.white).clipShape(shape)
                .overlay { shape.strokeBorder(Color.ink, lineWidth: big ? 2 : 1.5) }.accessibilityHidden(true)
            Text(verbatim: "Hii, \(name)").font(.system(size: big ? 32 : 23, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("hello")
        }
    }
}

/// Asks for the name, once after the first page and again from the settings.
struct NameView: View {
    var back: (() -> Void)?  // nil: there is no way around it
    let done: () -> Void
    @AppStorage(Hello.key) private var name = ""
    @State private var text = ""
    @FocusState private var typing: Bool
    static let longest = 20

    var body: some View {
        VStack(spacing: 0) {
            if let back { PageHead(title: "名前") { IconButton(name: "chevron.left", label: "戻る") { back() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() } }
            VStack(spacing: 0) {
                Spacer(minLength: 0).frame(maxHeight: back == nil ? 34 : 14)
                Hello(name: text.trimmed, big: true).frame(maxWidth: .infinity).padding(.bottom, 34)
                Text("名前を入力").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8).accessibilityHidden(true)
                TextField("", text: $text).font(.system(size: 20, weight: .bold)).textContentType(.nickname).autocorrectionDisabled().submitLabel(.done)
                    .focused($typing).onSubmit { if ready { set() } else { typing = true } }
                    .padding(.horizontal, 16).frame(height: 58).contentShape(Rectangle()).onTapGesture { typing = true }
                    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
                    .accessibilityLabel("名前を入力").accessibilityIdentifier("name")
                Spacer(minLength: 16)
                Button("決定") { set() }.buttonStyle(BigButton()).disabled(!ready).padding(.bottom, 16).accessibilityIdentifier("name-set")
            }
            .frame(maxWidth: 420).padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onAppear { text = name; typing = true }
    }
    private var ready: Bool { !text.trimmed.isEmpty }
    private func set() { typing = false; name = String(text.trimmed.prefix(Self.longest)); done() }
}
