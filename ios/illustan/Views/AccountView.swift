import AuthenticationServices
import SwiftUI

/// Settings > アカウント: signing in, or the account that is signed in.
struct AccountView: View {
    @Environment(Account.self) private var account
    let signedIn: Bool  // as it was when the page opened: it stays the same page while it closes
    let close: () -> Void
    var body: some View {
        ZStack { if !signedIn { SignInView(close: close) } else { SignedInView(close: close) } }
            .background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink).dynamicTypeSize(.large)
            .onAppear { account.clear() }
            .onChange(of: account.uid) { _, now in if now != nil { Haptic.right.play() }; close() }  // in or out: back to the settings
    }
}

private struct SignInView: View {
    @Environment(Account.self) private var account
    @State private var mail = ""
    @State private var password = ""
    @State private var new = false
    @State private var busy = false
    @FocusState private var field: Int?
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: new ? "新規登録" : "ログイン") { IconButton(name: "chevron.left", label: "戻る") { close() }.padding(.leading, -14).accessibilityIdentifier("account-back") } right: { EmptyView() }
            ScrollView {
                VStack(spacing: 0) {
                    TextField("", text: $mail, prompt: hint("メールアドレス")).textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.next).focused($field, equals: 0).onSubmit { field = 1 }
                        .modifier(Field { field = 0 }).accessibilityLabel("メールアドレス").accessibilityIdentifier("mail")
                    SecureField("", text: $password, prompt: hint("パスワード")).textContentType(Account.emulator ? .oneTimeCode : new ? .newPassword : .password)
                        .submitLabel(.go).focused($field, equals: 1).onSubmit { if ready { go() } }
                        .modifier(Field { field = 1 }).padding(.top, 12).accessibilityLabel("パスワード").accessibilityIdentifier("password")
                    if new { small("パスワードは6文字以上にしてください。").padding(.top, 8) }
                    Message().padding(.top, 10)
                    Button { go() } label: { if busy { ProgressView().tint(.white) } else { Text(new ? "新規登録" : "ログイン") } }
                        .buttonStyle(BigButton()).disabled(!ready).padding(.top, 14).accessibilityIdentifier("account-go")
                    Button(new ? "登録済みの方はログイン" : "アカウントを作成") { new.toggle(); account.clear() }
                        .font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle()).buttonStyle(Touch(feel: .pick)).padding(.top, 6).accessibilityIdentifier("account-other")
                    if !new {
                        Button("パスワードを忘れた方") { field = nil; Task { await account.forgot(mail.trimmed); tell() } }
                            .font(.system(size: 15)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle()).buttonStyle(Touch()).accessibilityIdentifier("account-forgot")
                    }
                    HStack(spacing: 12) { bar; Text("または").font(.system(size: 13)).foregroundStyle(Color.sub); bar }.padding(.vertical, 12)
                    AppleButton { r in Task { await account.apple(r); tell() } }
                    GoogleButton { Task { await account.google(); tell() } }.padding(.top, 12)
                    HStack(spacing: 16) {
                        Phone(name: "iPhone")
                        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 28, weight: .bold)).padding(.bottom, 22)
                        Phone(name: "新しい iPhone")
                    }
                    .padding(.top, 22).accessibilityHidden(true)
                    small("ログインすると、学習の記録が端末間で同期します。", .center).padding(.top, 12)
                }
                .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
    private var ready: Bool { !busy && !mail.trimmed.isEmpty && password.count >= 6 }
    private var bar: some View { Rectangle().fill(Color.line).frame(height: 2) }
    private func hint(_ s: String) -> Text { Text(s).foregroundStyle(Color.hint) }
    private func tell() { if account.error != nil { Haptic.wrong.play() } }
    private func go() {
        field = nil; busy = true
        Task {
            if new { await account.signUp(mail.trimmed, password) } else { await account.signIn(mail.trimmed, password) }
            busy = false; tell()
        }
    }
}

private struct SignedInView: View {
    @Environment(Account.self) private var account
    @State private var out = false
    @State private var delete = false
    @State private var proof = false
    @State private var busy = false
    @State private var name = ""  // stays while the page closes
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "アカウント") { IconButton(name: "chevron.left", label: "戻る") { close() }.padding(.leading, -14).accessibilityIdentifier("account-back") } right: { EmptyView() }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 16) { Text("アカウント"); Spacer(); Text(verbatim: name).fontWeight(.medium).foregroundStyle(Color.sub).lineLimit(1).truncationMode(.middle).accessibilityIdentifier("account-mail") }
                    .frame(height: 56).line()
                small("学習の記録が端末間で同期します。").padding(.top, 12).padding(.bottom, 22)
                Button { out = true } label: { row("ログアウト") }.accessibilityIdentifier("sign-out")
                Button { delete = true } label: { row("アカウントを削除", red: true) }.buttonStyle(Touch(feel: .warn)).accessibilityIdentifier("delete-account")
                Message().padding(.top, 14)
            }
            .buttonStyle(Touch()).font(.system(size: 16, weight: .bold)).padding(.horizontal, 20).disabled(busy)
            Spacer()
        }
        .onAppear { name = account.email ?? "Apple アカウント" }
        .alert("ログアウトしますか？", isPresented: $out) {
            Button("ログアウト", role: .destructive) { busy = true; Task { await account.signOut(); busy = false } }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        } message: { Text("この端末の学習の記録は削除されません。同期は停止します。") }
        .alert("アカウントを削除しますか？", isPresented: $delete) {
            Button("削除", role: .destructive) { run() }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        } message: { Text("クラウドの学習の記録を削除します。この端末の学習の記録は削除されません。") }
        .sheet(isPresented: $proof) { ProofView { run() } }
    }
    private func row(_ t: String, red: Bool = false) -> some View {
        HStack { Text(t); Spacer(); if red, busy { ProgressView() } else { Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.ink) } }
            .foregroundStyle(red ? Color.stop : Color.ink).frame(height: 56).contentShape(Rectangle()).line()
    }
    private func run() {
        busy = true
        Task {
            if await account.delete() { Haptic.erase.play() } else if account.needsProof { proof = true } else { Haptic.wrong.play() }
            busy = false
        }
    }
}

/// Is it really this person? Firebase only deletes an account shortly after its owner has signed in.
private struct ProofView: View {
    @Environment(Account.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var busy = false
    let done: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "アカウントを削除") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10) }
            VStack(spacing: 14) {
                Text("アカウントを削除する前に本人確認をします。").font(.system(size: 15)).frame(maxWidth: .infinity, alignment: .leading)
                // Apple first: an account that also has a password still needs Apple's code to be deleted.
                if account.with("apple.com") {
                    AppleButton { r in check { await account.proveApple(r) } }
                } else if account.with("password") {
                    SecureField("", text: $password, prompt: Text("パスワード").foregroundStyle(Color.hint)).textContentType(.password).modifier(Field {})
                        .accessibilityLabel("パスワード").accessibilityIdentifier("proof-password")
                    Button { check { await account.prove(password: password) } } label: { if busy { ProgressView().tint(.white) } else { Text("確認して削除") } }
                        .buttonStyle(BigButton()).disabled(busy || password.isEmpty)
                } else {
                    GoogleButton { check { await account.proveGoogle() } }
                }
                Message()
                Spacer()
            }
            .padding(.horizontal, 20).padding(.top, 8)
        }
        .background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .presentationDetents([.medium, .large]).onAppear { account.clear() }
    }
    private func check(_ work: @escaping () async -> Bool) {
        busy = true
        Task { if await work() { dismiss(); done() } else if account.error != nil { Haptic.wrong.play() }; busy = false }
    }
}

// MARK: parts
private struct Message: View {
    @Environment(Account.self) private var account
    var body: some View {
        if let t = account.error ?? account.info {
            Text(t).font(.system(size: 14, weight: .medium)).foregroundStyle(account.error == nil ? Color.ink : Color.stop).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("account-message")
        }
    }
}

private struct Field: ViewModifier {
    let focus: () -> Void
    func body(content: Content) -> some View {
        content.font(.system(size: 16, weight: .medium)).padding(.horizontal, 15).frame(height: 54).contentShape(Rectangle())
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.ink, lineWidth: 2.5) }
            .onTapGesture(perform: focus)
    }
}

private struct AppleButton: View {
    @Environment(Account.self) private var account
    @Environment(\.colorScheme) private var scheme
    let done: (Result<ASAuthorization, Error>) -> Void
    var body: some View {
        SignInWithAppleButton(.continue) { account.ask($0) } onCompletion: { done($0) }
            .signInWithAppleButtonStyle(scheme == .dark ? .white : .black).id(scheme).frame(height: 50).clipShape(Capsule()).accessibilityIdentifier("apple")
    }
}
/// The colors (by day and in the dark) and the mark are Google's own and must stay as they are.
private struct GoogleButton: View {
    @Environment(\.colorScheme) private var scheme
    private func hex(_ v: Int) -> Color { Color(red: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255) }
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image("google_g").resizable().frame(width: 20, height: 20)
                Text("Google で続ける").font(.system(size: 19, weight: .medium)).foregroundStyle(hex(scheme == .dark ? 0xE3E3E3 : 0x1F1F1F))
            }
            .frame(maxWidth: .infinity).frame(height: 50)
            .background(hex(scheme == .dark ? 0x131314 : 0xFFFFFF), in: Capsule()).overlay { Capsule().strokeBorder(hex(scheme == .dark ? 0x8E918F : 0x747775), lineWidth: 1) }.contentShape(Capsule())
        }
        .buttonStyle(Touch()).accessibilityIdentifier("google")
    }
}

/// What signing in is for: the same drawing and the same days on both phones.
private struct Phone: View {
    let name: String
    var body: some View {
        VStack(spacing: 5) {
            VStack(spacing: 12) {
                if let w = Library.shared.word("advertise") { PictureView(word: w, side: 72, color: false) }
                HStack(spacing: 3) { ForEach(0..<7, id: \.self) { i in Circle().fill(i < 4 ? Color.sun : .paper).overlay { Circle().strokeBorder(Color.ink, lineWidth: 1.5) }.frame(width: 8, height: 8) } }
            }
            .frame(width: 92, height: 132).overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 2.5) }
            Text(name).font(.system(size: 13, weight: .bold))
        }
    }
}

private func small(_ s: String, _ side: Alignment = .leading) -> some View { Text(s).font(.system(size: 13)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, alignment: side) }
extension String { var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) } }
extension Color { static let stop = Color(red: 216 / 255, green: 24 / 255, blue: 44 / 255) }
