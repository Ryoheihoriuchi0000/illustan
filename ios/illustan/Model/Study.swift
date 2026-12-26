import Foundation
import Observation

/// What the user has learned. A new word is asked three times on its first day; after the third right answer it is "覚えた" and comes back after 1, 3, 7, 14, 30 and 60 days;
/// a wrong answer sends it back to the start.
@Observable
final class Study {
    struct Mark: Codable {
        var step = 0, due = 0, ok = false, star = false, seen = false
        var at: Int?  // when it changed last; the newer one counts when two devices are put together
    }
    struct Today: Codable {
        var day: Int; var ids: [String]; var done: [String] = []
        var stage: [String: Int]?  // right answers today of a new word that is not done yet
        var plus: Bool?  // chosen while Plus was on: this list stays whole until the day ends
        var at: Int?  // when the user last did something with it; nil for a list the app has only made
    }
    struct Saved: Codable {
        var marks: [String: Mark] = [:]
        var book = "toeic/500"
        var perDay = 10
        var days: [Int] = []
        var today: [String: Today] = [:]
        var sound = true
        var core: [String: Int]?  // right answers for the drawings of "コア"; three make it "覚えた"
        var accent: String?  // the color chosen with Plus; it stays here while Plus is off
        var coreAt: [String: Int]?, setAt: Int?, erasedAt: Int?  // when a drawing of "コア" was answered, the settings were changed, the record was erased
    }
    static let rounds = 3  // right answers a new word needs on its first day
    static let freeLimit = 10  // new words a day without Plus, all books together
    static let gaps = [1, 3, 7, 14, 30, 60], over = gaps.count + 1  // a word at "over" does not come back

    private(set) var s: Saved
    private(set) var day: Int
    private(set) var plus = PlusStore.saved
    private let file: URL
    /// Something the account has to know about has changed.
    @ObservationIgnored var changed: () -> Void = {}
    private let lib = Library.shared

    static let folder = URL.applicationSupportDirectory
    init() {
        let dir = Self.folder
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appending(path: "progress.json")
        day = Self.now
        if let d = try? Data(contentsOf: file) {
            if let v = try? JSONDecoder().decode(Saved.self, from: d) { s = v } else {
                // Never write over a file that could not be read: keep it beside the new one.
                try? FileManager.default.moveItem(at: file, to: dir.appending(path: "progress-\(Int(Date.now.timeIntervalSince1970)).json"))
                s = Saved()
            }
        } else { s = Saved() }
        prepareToday(); paint()
    }

    func save() { if let d = try? JSONEncoder().encode(s) { try? d.write(to: file, options: .atomic) }; changed() }
    static var stamp: Int { Int(Date.now.timeIntervalSinceReferenceDate * 1000) }
    private func put(_ id: String, _ m: Mark) { var m = m; m.at = Self.stamp; s.marks[id] = m }

    // MARK: days
    private static let first = DateComponents(year: 2001, month: 1, day: 1)
    static var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }
    static func dayNumber(_ d: Date) -> Int {
        let c = calendar
        return c.dateComponents([.day], from: c.date(from: first)!, to: c.startOfDay(for: d)).day!
    }
    static var now: Int {
        #if DEBUG  // the UI test goes to the next day with this
        if let n = ProcessInfo.processInfo.environment["DAYS"].flatMap(Int.init) { return dayNumber(.now) + n }
        #endif
        return dayNumber(.now)
    }
    func refreshDay() {
        let n = Self.now
        if n != day { day = n; prepareToday() }
    }
    var streak: Int {
        let d = Set(s.days)
        var n = d.contains(day) ? day : day - 1, c = 0
        while d.contains(n) { c += 1; n -= 1 }
        return c
    }

    /// Monday to Sunday of this week: was there a day of study? (Day 0 was a Monday.)
    var week: [Bool] { let d = Set(s.days), monday = day - (day % 7 + 7) % 7; return (0..<7).map { d.contains(monday + $0) } }

    // MARK: book and today's words
    var book: Book { lib.book(s.book) }
    func setBook(_ id: String) { s.book = id; s.setAt = Self.stamp; prepareToday(); save() }
    func setPerDay(_ n: Int) { s.perDay = n; s.setAt = Self.stamp; prepareToday(resize: true); let book = s.book; s.today[book]?.at = Self.stamp; save() }
    /// What counts today. The number the user chose stays in the file, and comes back with Plus.
    var perDay: Int { plus ? s.perDay : min(s.perDay, Self.freeLimit) }
    /// Plus was bought, or ended on the day "ended".
    func setPlus(_ on: Bool, ended: Int? = nil) {
        guard on != plus else { return }
        plus = on
        if on { prepareToday() } else if let ended, ended < day {
            // It ended before today, so the words chosen for today go back to the free number.
            for k in s.today.keys { s.today[k]?.plus = nil }
        }
        paint(); save()
    }
    func setAccent(_ hex: String) { s.accent = hex; s.setAt = Self.stamp; paint(); save() }
    private func paint() { let t = Tone(plus ? s.accent ?? Tone.first : Tone.first); if Theme.shared.tone != t { Theme.shared.tone = t } }
    func setSound(_ on: Bool) { s.sound = on; s.setAt = Self.stamp; save() }

    func mark(_ id: String) -> Mark { s.marks[id] ?? Mark() }
    func isOK(_ id: String) -> Bool { s.marks[id]?.ok ?? false }
    func learned(in b: Book) -> Int { b.words.reduce(0) { $0 + (isOK(lib.words[$1].id) ? 1 : 0) } }
    var learnedAll: Int { s.marks.values.reduce(0) { $0 + ($1.ok ? 1 : 0) } }

    /// New words the user has met today, in every book.
    private var met: Int { Set(s.today.values.lazy.filter { $0.day == self.day }.flatMap { $0.ids }.filter { self.s.marks[$0]?.seen ?? false }).count }
    var today: Today {
        guard var t = s.today[s.book] else { return Today(day: day, ids: []) }
        if plus || t.plus == true { return t }
        var spare = max(0, Self.freeLimit - met)
        t.ids = t.ids.filter { if s.marks[$0]?.seen ?? false { return true }; spare -= 1; return spare >= 0 }
        return t
    }
    /// Today's free words are used up; the next ones need Plus.
    var needsPlus: Bool { !plus && met >= Self.freeLimit && hasMore }
    var newLeft: [String] { let t = today, d = Set(t.done); return t.ids.filter { !d.contains($0) } }
    var reviews: [String] {
        let t = Set(today.ids)
        return book.words.compactMap { i in
            let id = lib.words[i].id
            guard let m = s.marks[id], m.seen, m.due <= day, m.step < Self.over, !t.contains(id) else { return nil }
            return id
        }
    }
    /// The drawings on both sides of the ring: today's new words and all of today's reviews. Free places get the words of the next day (pale), and in a finished book the last ones learned.
    struct Side { var ids: [String], done: Set<String>, next: Set<String> = [] }
    var side: Side {
        let t = today, new = Set(t.ids)
        var o = Side(ids: t.ids, done: Set(t.done))
        for i in book.words where o.ids.count < 40 {
            let id = lib.words[i].id
            guard let m = s.marks[id], m.seen, m.step < Self.over, !new.contains(id) else { continue }
            // Right today: the next time is exactly one gap away.
            let right = m.ok && m.step > 0 && m.due == day + Self.gaps[min(m.step, Self.gaps.count) - 1]
            if right { o.done.insert(id) }
            if right || m.due <= day { o.ids.append(id) }
        }
        let next = fresh(10 - o.ids.count, except: Set(o.ids))
        o.ids += next; o.next = Set(next)
        if o.ids.count < 10 {
            let have = Set(o.ids), last = book.words.map { lib.words[$0].id }.filter { isOK($0) && !have.contains($0) }.suffix(10 - o.ids.count)
            o.ids += last; o.done.formUnion(last)
        }
        return o
    }
    /// Words of the book that have not been shown yet.
    private func fresh(_ n: Int, except: Set<String>) -> [String] {
        guard n > 0 else { return [] }
        var o: [String] = []
        for i in book.words {
            let id = lib.words[i].id
            if !(s.marks[id]?.seen ?? false), !except.contains(id) { o.append(id); if o.count == n { break } }
        }
        return o
    }
    private func prepareToday(resize: Bool = false) {
        s.today = s.today.filter { $0.value.day == day }
        if var t = s.today[s.book] {
            if !resize {
                guard plus, t.plus != true else { return }
                t.plus = true  // chosen before Plus: grows to the user's own number
                t.ids += fresh(perDay - t.ids.count, except: Set(t.ids))
                s.today[s.book] = t; return
            }
            if plus { t.plus = true }
            let keep = max(perDay, t.done.count)
            if t.ids.count > keep {
                let d = Set(t.done); var spare = keep - t.done.count
                t.ids = t.ids.filter { id in if d.contains(id) { return true }; spare -= 1; return spare >= 0 }
            } else { t.ids += fresh(keep - t.ids.count, except: Set(t.ids)) }
            s.today[s.book] = t
        } else { s.today[s.book] = Today(day: day, ids: fresh(perDay, except: []), plus: plus ? true : nil) }
    }
    /// Adds another day's worth of words after today's are finished.
    func addMore() {
        guard var t = s.today[s.book], !needsPlus else { return }
        if plus { t.plus = true }
        t.ids += fresh(plus ? s.perDay : min(perDay, Self.freeLimit - met), except: Set(t.ids))
        t.at = Self.stamp
        s.today[s.book] = t; save()
    }
    var hasMore: Bool { !fresh(1, except: Set(today.ids)).isEmpty }

    // MARK: answers
    /// How often a new word of today was right so far; nil for a word to review.
    func stage(_ id: String) -> Int? {
        guard let t = s.today[s.book], t.ids.contains(id), !t.done.contains(id) else { return nil }
        return t.stage?[id] ?? 0
    }
    func answer(_ id: String, right: Bool, firstTry: Bool) {
        var m = mark(id)
        m.seen = true
        if right, let n = stage(id), n + 1 < Self.rounds {
            // Read first, then write: reading "s" while a part of it is being changed stops the app.
            var stages = s.today[s.book]?.stage ?? [:]
            stages[id] = n + 1
            let book = s.book
            s.today[book]?.stage = stages
            s.today[book]?.at = Self.stamp
            m.due = day
        } else if right {
            m.ok = true
            m.step = firstTry ? min(m.step + 1, Self.over) : 1
            m.due = day + Self.gaps[min(m.step, Self.gaps.count) - 1]
            finishToday(id)
        } else { m.ok = false; m.step = 0; m.due = day }
        put(id, m)
        touchDay(); save()
    }
    /// "習得済み": the word is learned and does not come back.
    func skip(_ id: String) {
        var m = mark(id)
        m.seen = true; m.ok = true; m.step = Self.over
        put(id, m)
        finishToday(id); touchDay(); save()
    }
    // MARK: "コア"
    func coreCount(_ w: String) -> Int { s.core?[w] ?? 0 }
    func answerCore(_ w: String, right: Bool, firstTry: Bool) {
        var c = s.core ?? [:]
        if !right { c[w] = 0 } else if firstTry { c[w] = min((c[w] ?? 0) + 1, Self.rounds) }
        s.core = c
        var at = s.coreAt ?? [:]
        at[w] = Self.stamp
        s.coreAt = at; touchDay(); save()
    }
    func toggleStar(_ id: String) { var m = mark(id); m.star.toggle(); put(id, m); save() }
    func toggleOK(_ id: String) {
        var m = mark(id)
        if m.ok { m.ok = false; m.step = 0; m.due = day } else { m.ok = true; m.step = Self.over; finishToday(id) }
        m.seen = true
        put(id, m); save()
    }
    private func finishToday(_ id: String) {
        for (k, var t) in s.today where t.ids.contains(id) && !t.done.contains(id) { t.done.append(id); t.at = Self.stamp; s.today[k] = t }
    }
    // MARK: the account
    /// Takes in what another device has done. The words of today are looked at again, as some of them may be learned now.
    func take(_ v: Saved) {
        s = v
        if var t = s.today[s.book], t.day == day {
            // A word that was learned on the other device is not new here.
            t.ids = t.ids.filter { id in t.done.contains(id) || t.stage?[id] != nil || !(s.marks[id]?.seen ?? false) || s.marks[id]?.step == 0 }
            if t.ids.count < perDay, plus || met < Self.freeLimit { t.ids += fresh(min(perDay - t.ids.count, plus ? .max : Self.freeLimit - met), except: Set(t.ids)) }
            s.today[s.book] = t
        }
        prepareToday(); paint()
        if let d = try? JSONEncoder().encode(s) { try? d.write(to: file, options: .atomic) }
    }
    /// Another person's account: what is on the device belongs to the one before.
    func empty() { let keep = s; s = Saved(); s.sound = keep.sound; prepareToday(); paint(); save() }

    private func touchDay() { if !s.days.contains(day) { s.days.append(day) } }
    func eraseAll() { let keep = s; s = Saved(); s.book = keep.book; s.perDay = keep.perDay; s.sound = keep.sound; s.accent = keep.accent; s.setAt = keep.setAt; s.erasedAt = Self.stamp; prepareToday(); save() }
}
