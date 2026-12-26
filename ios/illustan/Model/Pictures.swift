import CryptoKit
import Foundation
import Observation

/// The drawings and the words under them. They come with the app, and the ones changed since are taken from the website when the app opens.
/// Without a connection, or when anything about a download is wrong, the drawing that came with the app stays.
@MainActor @Observable
final class Pictures {
    static let shared = Pictures()
    private static let server: URL = {
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["REMOTE"] { return URL(fileURLWithPath: p, isDirectory: true) }  // the test plays the website with a folder
        #endif
        return URL(string: "https://ryoheihoriuchi0000.github.io/roze/1/")!
    }()
    private struct Index: Codable { var pics: [String: String]; var more: String?; var ads: Bool? }

    /// Word id -> hash of the newer drawing that is already on this device.
    private var newer: [String: String] = [:]
    /// The words under the drawings and the colors, when the website has newer ones.
    private var extra: (hash: String, all: [String: More])?
    /// The switch for the advertisements ("ads" in the index of the website): off until the website says otherwise. The last answer is kept on this device.
    private(set) var ads = false
    @ObservationIgnored private var lastCheck = Date.distantPast
    @ObservationIgnored private var busy = false
    private let dir: URL
    private let session: URLSession

    private init() {
        var d = URL.applicationSupportDirectory.appending(path: "pics")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        var r = URLResourceValues()
        r.isExcludedFromBackup = true
        try? d.setResourceValues(r)
        dir = d
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 20
        c.httpMaximumConnectionsPerHost = 6
        session = URLSession(configuration: c)
        if let data = try? Data(contentsOf: dir.appending(path: "index.json")), let i = try? JSONDecoder().decode(Index.self, from: data) { use(i) }
    }

    /// Two words with the same key show the same drawing.
    func key(_ w: Word) -> String { newer[w.id] ?? "\(w.o)" }
    func text(_ w: Word) -> Data {
        if let h = newer[w.id], let d = try? Data(contentsOf: file(h)) { return d }
        return bundled(w)
    }
    private func bundled(_ w: Word) -> Data { Library.shared.pics.subdata(in: w.o ..< w.o + w.l) }
    private nonisolated func file(_ h: String) -> URL { dir.appending(path: h + ".txt") }
    private nonisolated static func hash(_ d: Data) -> String { String(SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined().prefix(16)) }

    private func more(_ w: Word) -> More? { if let e = extra { e.all[w.id] } else { Library.shared.more[w.id] } }
    var version: String { extra?.hash ?? "" }
    func note(_ w: Word) -> String? { more(w)?.n }
    func approved(_ w: Word) -> Bool { more(w)?.a == true }
    /// Line of the drawing -> its color. Empty when the colors were made for another version of the drawing.
    func colors(_ w: Word, _ drawing: Data) -> [Int: Substring] {
        guard let m = more(w), let c = m.c, m.h == String(Self.hash(drawing).prefix(8)) else { return [:] }
        return Dictionary(c.split(separator: ",").compactMap { p in
            let q = p.split(separator: ":")
            return q.count == 2 ? Int(q[0]).map { ($0, q[1]) } : nil
        }, uniquingKeysWith: { $1 })
    }

    /// Keeps what the index lists, is not already in the app, and is here in full.
    private func use(_ i: Index) {
        if ads != (i.ads ?? false) { ads = i.ads ?? false }
        var n: [String: String] = [:]
        for (id, h) in i.pics {
            guard let w = Library.shared.word(id), FileManager.default.fileExists(atPath: file(h).path), Self.hash(bundled(w)) != h else { continue }
            n[id] = h
        }
        if n != newer { newer = n }
        if let h = i.more, h != extra?.hash, let d = try? Data(contentsOf: file(h)), let a = try? JSONDecoder().decode([String: More].self, from: d) { extra = (h, a) }
    }

    /// Asks the website for newer drawings, at most once in ten minutes.
    func refresh() async {
        guard !busy, Date.now.timeIntervalSince(lastCheck) > 600 else { return }
        busy = true
        defer { busy = false }
        guard let data = await get("index.json"), let i = try? JSONDecoder().decode(Index.self, from: data),
              (Array(i.pics.values) + (i.more.map { [$0] } ?? [])).allSatisfy({ $0.count == 16 && $0.allSatisfy(\.isHexDigit) }) else { return }
        var want = Set(i.pics.compactMap { id, h -> String? in
            guard let w = Library.shared.word(id), !FileManager.default.fileExists(atPath: file(h).path), Self.hash(bundled(w)) != h else { return nil }
            return h
        })
        if let h = i.more, !FileManager.default.fileExists(atPath: file(h).path) { want.insert(h) }
        var whole = true
        await withTaskGroup(of: Bool.self) { g in
            for h in want {
                g.addTask {
                    guard let d = await self.get("p/\(h).txt"), Self.hash(d) == h else { return false }
                    return (try? d.write(to: self.file(h), options: .atomic)) != nil
                }
            }
            for await ok in g where !ok { whole = false }
        }
        try? data.write(to: dir.appending(path: "index.json"), options: .atomic)
        use(i)
        let keep = Set(i.pics.values.map { $0 + ".txt" } + [(i.more ?? "") + ".txt", "index.json"])
        for f in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] where !keep.contains(f) { try? FileManager.default.removeItem(at: dir.appending(path: f)) }
        if whole { lastCheck = .now }  // otherwise the rest is taken the next time the app opens
    }
    private func get(_ path: String) async -> Data? {
        #if DEBUG
        if Self.server.isFileURL { return try? Data(contentsOf: Self.server.appending(path: path)) }
        #endif
        guard let (d, r) = try? await session.data(from: Self.server.appending(path: path)), (r as? HTTPURLResponse)?.statusCode == 200, d.count < 8_000_000 else { return nil }
        return d
    }
}
