import FirebaseCore
import FirebaseFirestore
import Foundation
import UIKit

/// Keeps the record of the device and the one in the account equal. users/{uid}/parts/{part}: 33 small documents, see Merge.
/// Every change goes up a few seconds later; what other devices do comes down at once. Which side wins is settled in Merge alone.
@MainActor
final class Sync {
    static let shared = Sync()
    weak var study: Study?
    /// The account was found to be deleted elsewhere; asks Account.
    var gone: () async -> Bool = { false }

    private let db: Firestore
    private var uid: String?
    private var listener: ListenerRegistration?
    private var turn = 0  // answers to an older start are thrown away
    private var ready = false  // nothing is sent before the first look at what is there
    private var words: [String: Merge.Words] = [:], main: Merge.Main?  // the cloud, as last seen
    private var busy = false, again = false, waiting: Task<Void, Never>?
    private static let limit: TimeInterval = 30
    private static let keep = UserDefaults.standard
    /// The account whose record is on this device; "deleted" after the account was deleted.
    private static var owner: String? { get { keep.string(forKey: "sync.owner") } set { keep.set(newValue, forKey: "sync.owner") } }

    private init() {
        db = Firestore.firestore()
        let s = db.settings
        s.cacheSettings = MemoryCacheSettings()
        if Account.emulator { s.host = "localhost:8080"; s.isSSLEnabled = false }
        db.settings = s
    }
    private func parts(_ uid: String) -> CollectionReference { db.collection("users").document(uid).collection("parts") }

    // MARK: start and stop
    func start(uid: String) {
        stop()
        guard let study else { return }
        self.uid = uid
        let mine = turn
        if let o = Self.owner, o != uid, o != "deleted" {
            // Another person: nothing of the one before goes into this account. It is kept for them, as part of it may not be sent yet.
            if let d = try? JSONEncoder().encode(study.s) { try? d.write(to: Self.copy(o), options: .atomic) }
            study.empty()
        }
        if Self.owner != "deleted" { Self.owner = uid }
        if let d = try? Data(contentsOf: Self.copy(uid)), let v = try? JSONDecoder().decode(Study.Saved.self, from: d) {
            study.take(Merge.join(study.s, words: Merge.words(v), main: Merge.main(v), day: Self.day))
            try? FileManager.default.removeItem(at: Self.copy(uid))
        }
        listener = parts(uid).addSnapshotListener(includeMetadataChanges: true) { [weak self] snap, error in
            MainActor.assumeIsolated {
                guard let self, mine == self.turn else { return }
                guard let snap else { self.later(15) { self.start(uid: uid) }; return }
                // An empty cache does not mean that the account is empty.
                guard !snap.metadata.isFromCache else { return }
                if self.ready, snap.documentChanges.contains(where: { $0.type == .removed }) { self.vanished(uid); return }
                let docs = self.ready ? snap.documentChanges(includeMetadataChanges: true).filter { $0.type != .removed }.map(\.document) : snap.documents
                self.receive(docs.filter { !$0.metadata.hasPendingWrites })
            }
        }
    }
    func stop() {
        listener?.remove(); listener = nil
        waiting?.cancel(); waiting = nil
        uid = nil; ready = false; words = [:]; main = nil; turn += 1
    }
    private static func copy(_ uid: String) -> URL { Study.folder.appending(path: "progress-of-\(uid).json") }
    private static func day(_ ms: Int) -> Int { Study.dayNumber(Date(timeIntervalSinceReferenceDate: Double(ms) / 1000)) }

    // MARK: down
    private func receive(_ docs: [DocumentSnapshot]) {
        guard let study, let uid else { return }
        if !ready {
            // After an account was deleted here, a new one takes over what is on the device; one that already has a record does not.
            if Self.owner == "deleted", !docs.isEmpty { study.empty() }
            Self.owner = uid; ready = true
        }
        var w: [String: Merge.Words] = [:], m: Merge.Main?
        for d in docs { if let j = d.data()?["json"] as? String { if d.documentID == "main" { m = Merge.read(j) } else if let v: Merge.Words = Merge.read(j) { w[d.documentID] = v } } }
        words.merge(w) { $1 }
        if let m { main = m }
        // What this device has sent itself comes back too: then there is nothing to do.
        let mine = Merge.words(study.s), my = Merge.main(study.s)
        if w.contains(where: { $1 != mine[$0] }) || (m.map { Merge.join(my, $0, day: Self.day) != my } ?? false) {
            study.take(Merge.join(study.s, words: w, main: m, day: Self.day))
        }
        soon()
    }
    /// Somebody deletes the record in the cloud: the account is being deleted on another device. Sending it again would leave it there for ever.
    private func vanished(_ uid: String) {
        stop()
        later(12) { Task { if await !self.gone() { self.start(uid: uid) } } }
    }

    // MARK: up
    /// After a change: a few answers are sent together.
    func soon() { if ready { later(3) { Task { await self.flush() } } } }
    private func later(_ s: Double, _ work: @escaping @MainActor () -> Void) {
        waiting?.cancel()
        waiting = Task { try? await Task.sleep(for: .seconds(s)); if !Task.isCancelled { work() } }
    }
    private var open: [String] {
        guard let study else { return [] }
        let w = Merge.words(study.s), m = Merge.main(study.s)
        return (main.map { Merge.join(m, $0, day: Self.day) != $0 } ?? true ? ["main"] : []) + Merge.parts.dropLast().filter { w[$0]! != words[$0] ?? [:] }
    }
    func flush() async {
        guard let uid, ready else { return }
        if busy { again = true; return }
        busy = true
        defer { busy = false }
        let mine = turn
        var failed = false
        repeat {
            again = false; failed = false
            for p in open {
                let ref = parts(uid).document(p)
                // Looks first: what another device has written in the meantime is not written over.
                guard let d: DocumentSnapshot = try? await FB.value(timeout: Self.limit, { ref.getDocument(source: .server, completion: $0) }), mine == turn else { failed = true; break }
                if d.exists { receive([d]) }
                guard let study, open.contains(p) else { continue }
                let w = Merge.words(study.s)[p] ?? [:], m = main.map { Merge.join(Merge.main(study.s), $0, day: Self.day) } ?? Merge.main(study.s)
                let body: [String: Any] = ["id": p, "modified": Study.stamp, "json": p == "main" ? Merge.text(m) : Merge.text(w)]
                guard (try? await FB.run(timeout: Self.limit, { ref.setData(body, merge: true, completion: $0) })) != nil, mine == turn else { failed = true; break }
                if p == "main" { main = m } else { words[p] = w }
            }
        } while again && !failed && mine == turn
        if failed, mine == turn { later(15) { Task { await self.flush() } } }
    }
    /// The app is in front again: what could not be sent goes now.
    func back() { if ready { Task { await flush() } } }
    /// Time is asked for first; otherwise iOS stops the app before it has sent.
    func leave() {
        guard uid != nil, ready else { return }
        var id = UIBackgroundTaskIdentifier.invalid
        func end() { if id != .invalid { UIApplication.shared.endBackgroundTask(id); id = .invalid } }
        id = UIApplication.shared.beginBackgroundTask(withName: "sync") { MainActor.assumeIsolated { end() } }
        Task { await flush(); end() }
    }

    // MARK: the end of an account
    func deleteAll(uid: String) async -> Bool {
        let c = parts(uid)
        guard let s: QuerySnapshot = try? await FB.value(timeout: Self.limit, { c.getDocuments(source: .server, completion: $0) }) else { return false }
        for d in s.documents { guard (try? await FB.run(timeout: Self.limit, { d.reference.delete(completion: $0) })) != nil else { return false } }
        return true
    }
    func forget(uid: String) { if Self.owner == uid { Self.owner = "deleted" }; try? FileManager.default.removeItem(at: Self.copy(uid)) }
}
