import AuthenticationServices
import CryptoKit
import FirebaseAuth
import FirebaseCore
import Foundation
import Observation

/// The account, for those who want their record on more than one device. Everything works without one, and then nothing leaves the device.
@MainActor @Observable
final class Account {
    private(set) var uid: String?
    private(set) var email: String?
    var error: String?
    private(set) var info: String?
    /// Deleting needs a fresh proof that it is really this person.
    var needsProof = false

    @ObservationIgnored private var handle: AuthStateDidChangeListenerHandle?
    @ObservationIgnored private var nonce: String?
    @ObservationIgnored private var appleCode: String?  // from the proof with Apple; ends the connection there, once

    /// Without the settings file of Firebase there is no account in the app at all.
    static let on: Bool = emulator || Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
    /// The UI test uses a Firebase on the same machine; the real one is never touched.
    static var emulator: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["CLOUD"] == "emulator"
        #else
        false
        #endif
    }

    init(study: Study) {
        guard Self.on else { return }
        if FirebaseApp.app() == nil {
            if Self.emulator {
                let o = FirebaseOptions(googleAppID: "1:1234567890:ios:0123456789abcdef", gcmSenderID: "1234567890")
                o.projectID = "demo-roze"; o.apiKey = "A" + String(repeating: "0", count: 38)
                FirebaseApp.configure(options: o)
                Auth.auth().useEmulator(withHost: "localhost", port: 9099)
            } else { FirebaseApp.configure() }
        }
        Auth.auth().languageCode = "ja"
        #if DEBUG
        if ProcessInfo.processInfo.environment["FRESH"] != nil { try? Auth.auth().signOut() }  // the test plays a new phone
        #endif
        Sync.shared.study = study
        study.changed = { Sync.shared.soon() }
        Sync.shared.gone = { [weak self] in await self?.gone() ?? false }
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            MainActor.assumeIsolated { self?.use(user) }
        }
    }
    private func use(_ user: User?) {
        email = user?.email
        guard user?.uid != uid else { return }
        uid = user?.uid
        if let uid { Sync.shared.start(uid: uid) } else { Sync.shared.stop() }
    }
    private var user: User? { Auth.auth().currentUser }

    // MARK: in
    func signIn(_ mail: String, _ password: String) async { await enter { Auth.auth().signIn(withEmail: mail, password: password, completion: $0) } }
    func signUp(_ mail: String, _ password: String) async { await enter { Auth.auth().createUser(withEmail: mail, password: password, completion: $0) } }
    func google() async {
        clear()
        do { if let c = try await GoogleSignIn.shared.credential() { await enter { Auth.auth().signIn(with: c, completion: $0) } } } catch { self.error = Self.text(error) }
    }
    func apple(_ r: Result<ASAuthorization, Error>) async {
        clear()
        if let c = appleCredential(r) { await enter { Auth.auth().signIn(with: c, completion: $0) } }
    }
    private func enter(_ work: (@escaping @Sendable (AuthDataResult?, Error?) -> Void) -> Void) async {
        clear()
        do { use(try await FB.value(timeout: 30, work).user) } catch { self.error = Self.text(error) }
    }
    func clear() { error = nil; info = nil }

    func forgot(_ mail: String) async {
        clear()
        guard !mail.isEmpty else { error = "メールアドレスを入力してください。"; return }
        do {
            try await FB.run(timeout: 30) { Auth.auth().sendPasswordReset(withEmail: mail, completion: $0) }
            info = "パスワードを再設定するメールを送信しました。"
        } catch { self.error = Self.text(error) }
    }

    // MARK: out
    /// What is not sent yet goes first. The record stays on the device.
    func signOut() async {
        await Sync.shared.flush()
        Sync.shared.stop()
        try? Auth.auth().signOut()
        use(nil)
    }

    /// First the record in the cloud, then the account: the other way round, data would stay that nobody can read or delete.
    @discardableResult func delete() async -> Bool {
        clear(); needsProof = false
        guard let user else { return false }
        // Whether a proof is needed is settled before anything is deleted. With Apple it always is: ending the connection there needs its code.
        if with("apple.com") {
            guard appleCode != nil else { needsProof = true; return false }
        } else if !(await fresh(user)) { needsProof = true; return false }
        let uid = user.uid
        Sync.shared.stop()
        guard await Sync.shared.deleteAll(uid: uid) else {
            error = "クラウドのデータを削除できませんでした。通信状況を確認して、もう一度お試しください。"
            Sync.shared.start(uid: uid)
            return false
        }
        do {
            if let code = appleCode {
                appleCode = nil
                try? await FB.run(timeout: 15) { done in Auth.auth().revokeToken(withAuthorizationCode: code) { done($0) } }
            }
            try await FB.run(timeout: 30) { user.delete(completion: $0) }
            Sync.shared.forget(uid: uid)
            use(nil)
            return true
        } catch {
            // The account is still there: the record is sent again from the device.
            needsProof = (error as NSError).code == AuthErrorCode.requiresRecentLogin.rawValue
            if !needsProof { self.error = Self.text(error) }
            Sync.shared.start(uid: uid)
            return false
        }
    }
    /// The record vanished from the cloud: was the account deleted on another device?
    func gone() async -> Bool {
        guard let user else { return true }
        do { try await FB.run(timeout: 20) { user.reload(completion: $0) }; return false } catch {
            let c = AuthErrorCode(rawValue: (error as NSError).code)
            guard c == .userNotFound || c == .userTokenExpired || c == .userDisabled || c == .invalidUserToken else { return false }
            let uid = user.uid
            try? Auth.auth().signOut()
            Sync.shared.forget(uid: uid); use(nil)
            return true
        }
    }

    // MARK: proof
    func with(_ provider: String) -> Bool { user?.providerData.contains { $0.providerID == provider } ?? false }
    /// Firebase refuses to delete five minutes after the last sign-in.
    private func fresh(_ user: User) async -> Bool {
        guard let r: AuthTokenResult = try? await FB.value(timeout: 15, { user.getIDTokenResult(forcingRefresh: false, completion: $0) }) else { return false }
        return Date.now.timeIntervalSince(r.authDate) < 4 * 60
    }
    func prove(password: String) async -> Bool {
        guard let mail = user?.email else { return false }
        return await prove(EmailAuthProvider.credential(withEmail: mail, password: password))
    }
    func proveGoogle() async -> Bool {
        clear()
        do { guard let c = try await GoogleSignIn.shared.credential() else { return false }; return await prove(c) } catch { self.error = Self.text(error); return false }
    }
    func proveApple(_ r: Result<ASAuthorization, Error>) async -> Bool {
        clear()
        guard let c = appleCredential(r) else { return false }
        if case .success(let a) = r, let id = a.credential as? ASAuthorizationAppleIDCredential { appleCode = id.authorizationCode.flatMap { String(data: $0, encoding: .utf8) } }
        return await prove(c)
    }
    private func prove(_ c: AuthCredential) async -> Bool {
        clear()
        guard let user else { return false }
        do { _ = try await FB.value(timeout: 30) { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in user.reauthenticate(with: c, completion: done) }; return true } catch { self.error = Self.text(error); return false }
    }

    // MARK: Apple
    func ask(_ r: ASAuthorizationAppleIDRequest) {
        let n = Random.text()
        nonce = n
        r.requestedScopes = [.email]
        r.nonce = SHA256.hash(data: Data(n.utf8)).map { String(format: "%02x", $0) }.joined()
    }
    private func appleCredential(_ r: Result<ASAuthorization, Error>) -> AuthCredential? {
        switch r {
        case .failure(let e):
            if (e as? ASAuthorizationError)?.code != .canceled { error = "Apple でログインできませんでした。" }  // closed by the user: nothing to say
            return nil
        case .success(let a):
            guard let id = a.credential as? ASAuthorizationAppleIDCredential, let nonce, let t = id.identityToken, let token = String(data: t, encoding: .utf8) else {
                error = "Apple でログインできませんでした。"
                return nil
            }
            return OAuthProvider.appleCredential(withIDToken: token, rawNonce: nonce, fullName: nil)
        }
    }

    private static func text(_ e: Error) -> String {
        if e is FB.Failure || e is URLError { return "接続できませんでした。通信状況を確認して、もう一度お試しください。" }
        return switch AuthErrorCode(rawValue: (e as NSError).code) {
        case .wrongPassword, .invalidCredential, .userNotFound: "メールアドレスかパスワードが違います。"
        case .emailAlreadyInUse, .credentialAlreadyInUse, .accountExistsWithDifferentCredential: "このメールアドレスは登録済みです。ログインしてください。"
        case .invalidEmail: "メールアドレスの形式が正しくありません。"
        case .weakPassword: "パスワードは6文字以上にしてください。"
        case .networkError: "接続できませんでした。通信状況を確認して、もう一度お試しください。"
        case .tooManyRequests: "試行回数が多すぎます。しばらく待ってから、もう一度お試しください。"
        default: "エラーが発生しました。もう一度お試しください。"  // Firebase only has English
        }
    }
}

enum Random {
    static func text() -> String {
        var b = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, b.count, &b)
        return url(Data(b))
    }
    static func url(_ d: Data) -> String { d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
}

/// Google's sign-in page in the system's own window (OAuth with PKCE), without a package of Google's.
@MainActor
final class GoogleSignIn: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = GoogleSignIn()
    private var session: ASWebAuthenticationSession?
    struct Failed: Error {}

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    /// nil: closed by the user.
    func credential() async throws -> AuthCredential? {
        if session != nil { return nil }
        guard let client = FirebaseApp.app()?.options.clientID else { throw Failed() }
        let scheme = client.split(separator: ".").reversed().joined(separator: "."), back = scheme + ":/oauth2redirect"
        let verifier = Random.text(), state = Random.text()
        var u = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        u.queryItems = ["client_id": client, "redirect_uri": back, "response_type": "code", "scope": "openid email", "state": state,
                        "code_challenge": Random.url(Data(SHA256.hash(data: Data(verifier.utf8)))), "code_challenge_method": "S256"].map { URLQueryItem(name: $0, value: $1) }
        let page = u.url!
        defer { session = nil }
        let got: URL? = try await withCheckedThrowingContinuation { c in
            let s = ASWebAuthenticationSession(url: page, callback: .customScheme(scheme)) { url, e in
                if (e as? ASWebAuthenticationSessionError)?.code == .canceledLogin { c.resume(returning: nil) } else if let e { c.resume(throwing: e) } else { c.resume(returning: url) }
            }
            s.presentationContextProvider = self
            session = s
            if !s.start() { c.resume(throwing: Failed()) }
        }
        guard let got else { return nil }
        let q = URLComponents(url: got, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard q.first(where: { $0.name == "state" })?.value == state, let code = q.first(where: { $0.name == "code" })?.value else { throw Failed() }
        var r = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!, timeoutInterval: 30)
        r.httpMethod = "POST"
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = ["grant_type": "authorization_code", "code": code, "client_id": client, "redirect_uri": back, "code_verifier": verifier].map { URLQueryItem(name: $0, value: $1) }
        r.httpBody = Data((form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").utf8)  // URLComponents leaves "+" as it is
        let (d, _) = try await URLSession.shared.data(for: r)
        guard let j = try JSONSerialization.jsonObject(with: d) as? [String: Any], let id = j["id_token"] as? String, let access = j["access_token"] as? String else { throw Failed() }
        return GoogleAuthProvider.credential(withIDToken: id, accessToken: access)
    }
}

/// Waits for Firebase's answer. The "await" versions Swift makes by itself are not used: in a sister app they broke concurrency after the first write.
enum FB {
    enum Failure: Error { case empty, timedOut }
    static func run(timeout: TimeInterval? = nil, _ work: (@escaping @Sendable (Error?) -> Void) -> Void) async throws {
        let _: Bool = try await value(timeout: timeout) { done in work { done($0 == nil ? true : nil, $0) } }
    }
    static func value<T>(timeout: TimeInterval? = nil, _ work: (@escaping @Sendable (T?, Error?) -> Void) -> Void) async throws -> T {
        let once = Once()
        return try await withCheckedThrowingContinuation { (c: CheckedContinuation<T, Error>) in
            if let timeout { DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { if once.take() { c.resume(throwing: Failure.timedOut) } } }
            work { v, e in
                guard once.take() else { return }
                if let v { c.resume(returning: v) } else { c.resume(throwing: e ?? Failure.empty) }
            }
        }
    }
    private final class Once: @unchecked Sendable {
        private let lock = NSLock()
        private var used = false
        func take() -> Bool { lock.withLock { defer { used = true }; return !used } }
    }
}
