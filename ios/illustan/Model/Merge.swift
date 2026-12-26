import Foundation

/// The record of one person as it lies in the account: 32 parts with the words, and "main" with the rest.
/// Putting two devices together gives the same result in either order, so they always end up equal.
enum Merge {
    typealias Saved = Study.Saved
    static let parts = (0..<32).map { String(format: "%02d", $0) } + ["main"]

    /// The part a word belongs to. Never change this: the parts lie in the accounts.
    static func part(of id: String) -> String {
        let h = id.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 }
        return parts[Int(h % 32)]
    }

    struct Main: Codable, Equatable {
        struct List: Codable, Equatable { var day: Int, ids: [String], done: [String], stage: [String: Int], plus: Bool, at: Int }
        var days: [Int] = []
        var core: [String: [Int]] = [:]  // right answers, when
        var today: [String: List] = [:]
        var book = "", perDay = 10, sound = true, accent = "", setAt = 0
        var erasedAt = 0
    }
    typealias Words = [String: [Int]]  // step, due, 1 ok + 2 star + 4 seen, when

    // MARK: what is on the device, as parts
    static func words(_ s: Saved) -> [String: Words] {
        var o = Dictionary(uniqueKeysWithValues: parts.dropLast().map { ($0, Words()) })
        for (id, m) in s.marks { o[part(of: id)]![id] = [m.step, m.due, (m.ok ? 1 : 0) + (m.star ? 2 : 0) + (m.seen ? 4 : 0), m.at ?? 0] }
        return o
    }
    static func main(_ s: Saved) -> Main {
        var m = Main(days: s.days.sorted(), book: s.book, perDay: s.perDay, sound: s.sound, accent: s.accent ?? "", setAt: s.setAt ?? 0, erasedAt: s.erasedAt ?? 0)
        for (w, n) in s.core ?? [:] { m.core[w] = [n, s.coreAt?[w] ?? 0] }
        // Only lists the user has worked on: one the app has just made on a new phone must not push out the real one.
        for (b, t) in s.today { if let at = t.at { m.today[b] = .init(day: t.day, ids: t.ids, done: t.done.sorted(), stage: t.stage ?? [:], plus: t.plus ?? false, at: at) } }
        return m
    }
    static func text<T: Encodable>(_ v: T) -> String {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        return (try? e.encode(v)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }
    static func read<T: Decodable>(_ t: String) -> T? { try? JSONDecoder().decode(T.self, from: Data(t.utf8)) }

    // MARK: two devices
    /// The newer one; at the same time the larger one, so that both devices choose the same.
    static func newer(_ a: [Int], _ b: [Int]) -> [Int] {
        guard a.last == b.last else { return (a.last ?? 0) > (b.last ?? 0) ? a : b }
        return a.lexicographicallyPrecedes(b) ? b : a
    }
    static func join(_ a: Main, _ b: Main, day: (Int) -> Int) -> Main {
        var o = max(a.setAt, b.setAt) == a.setAt && (a.setAt != b.setAt || text(a.set) >= text(b.set)) ? a : b
        o.erasedAt = max(a.erasedAt, b.erasedAt)
        // What one device had before the other one erased everything does not come back.
        func days(_ m: Main) -> [Int] { m.erasedAt == o.erasedAt ? m.days : m.days.filter { $0 > day(o.erasedAt) } }
        o.days = Array(Set(days(a) + days(b))).sorted()
        o.core = a.core.merging(b.core, uniquingKeysWith: newer).filter { $0.value.last! > o.erasedAt || o.erasedAt == 0 }
        o.today = a.today.merging(b.today) { x, y in
            guard x.day == y.day else { return x.day > y.day ? x : y }
            var (new, old) = x.at > y.at || (x.at == y.at && text(x) >= text(y)) ? (x, y) : (y, x)
            // The words answered on the other device stay in today's list: they count as today's.
            let have = Set(new.ids)
            new.ids += old.ids.filter { !have.contains($0) && (old.done.contains($0) || old.stage[$0] != nil) }
            new.done = Array(Set(new.done + old.done)).sorted()
            old.stage = old.stage.filter { !new.done.contains($0.key) }
            new.stage = new.stage.merging(old.stage, uniquingKeysWith: max)
            new.plus = new.plus || old.plus
            return new
        }
        .filter { $0.value.at > o.erasedAt }
        return o
    }

    /// Puts what came from the account into the record of the device.
    static func join(_ s: Saved, words: [String: Words], main r: Main?, day: (Int) -> Int) -> Saved {
        var o = s
        if let r {
            let m = join(main(s), r, day: day)
            o.days = m.days
            o.core = m.core.isEmpty ? nil : m.core.mapValues { $0[0] }
            o.coreAt = m.core.isEmpty ? nil : m.core.mapValues { $0[1] }
            if m.setAt > 0 || !m.book.isEmpty { o.book = m.book; o.perDay = m.perDay; o.sound = m.sound; o.accent = m.accent.isEmpty ? nil : m.accent; o.setAt = m.setAt == 0 ? nil : m.setAt }
            if m.erasedAt > s.erasedAt ?? 0 { o.today = [:] }
            o.erasedAt = m.erasedAt == 0 ? nil : m.erasedAt
            for (b, t) in m.today { o.today[b] = .init(day: t.day, ids: t.ids, done: t.done, stage: t.stage.isEmpty ? nil : t.stage, plus: t.plus ? true : nil, at: t.at) }
        }
        for (id, w) in words.values.joined() where w.count == 4 {
            let l = o.marks[id].map { [$0.step, $0.due, ($0.ok ? 1 : 0) + ($0.star ? 2 : 0) + ($0.seen ? 4 : 0), $0.at ?? 0] }
            let n = l.map { newer($0, w) } ?? w
            if n != l { o.marks[id] = .init(step: n[0], due: n[1], ok: n[2] & 1 > 0, star: n[2] & 2 > 0, seen: n[2] & 4 > 0, at: n[3] == 0 ? nil : n[3]) }
        }
        if let e = o.erasedAt { o.marks = o.marks.filter { ($0.value.at ?? 0) > e } }
        return o
    }
}
private extension Merge.Main {
    var set: [String] { [book, String(perDay), String(sound), accent] }
}
