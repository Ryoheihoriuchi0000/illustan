import Foundation

/// The drawings of the tab "コア": one for a preposition, a conjunction, a part of a word and so on, and what can be learned from it.
/// Made by ios/tools/core. Everything here is free.
struct Core: Decodable, Identifiable, Hashable {
    /// A phrase or a word under the drawing: one of the app's own words ("id" alone), or with its own drawing here.
    struct Item: Decodable, Identifiable {
        let id: String?, w: String?, ja: String?, en: String?, tr: String?, p: String?
        let rest: String?, mean: String?  // "port", "運ぶ" of trans- ＋ port
    }
    let w: String, ja: String, p: String
    let items: [Item]
    let ask: [[String]]  // a sentence with "＿" in place of this word, and its translation
    let near: [String]   // these fit the same sentence too, so they are never offered beside it
    let ex: [[String]]?  // example sentences
    var id: String { w }
    var isPart: Bool { w.hasPrefix("-") || w.hasSuffix("-") }
    static func == (a: Core, b: Core) -> Bool { a.w == b.w }
    func hash(into h: inout Hasher) { h.combine(w) }
}
struct CoreGroup: Decodable, Identifiable {
    let name: String, cores: [Core]
    var id: String { name }
    private struct File: Decodable { let groups: [CoreGroup] }
    static let all: [CoreGroup] = (try! JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.main.url(forResource: "core", withExtension: "json")!))).groups
}

/// About one drawing: nine questions, four about it and five about others of its group. About a group: ten. A missed one comes back at the end.
@MainActor @Observable
final class CoreQuiz: Identifiable {
    struct Question: Identifiable { let id = UUID(); let core: Core, en: String, tr: String, choices: [Core]; var again = false }
    let id = UUID()
    let total: Int
    private(set) var queue: [Question] = []
    private(set) var right = 0  // at the first try
    private(set) var picked: Core?  // the answer; the drawings stay until the user goes on
    private let study: Study

    /// The group of a quiz over the whole group; nil when it is about one drawing.
    let group: CoreGroup?
    static let length = 10

    /// Ten drawings of the group, those with the fewest right answers first, so all of them come before one comes again.
    init(group: CoreGroup, study: Study) {
        self.study = study; self.group = group
        let few = group.cores.enumerated().sorted { (study.coreCount($0.element.w), $0.offset) < (study.coreCount($1.element.w), $1.offset) }.prefix(Self.length)
        let q = few.shuffled().flatMap { Self.ask($0.element, 1, group) }
        total = q.count; queue = q
    }
    private static func ask(_ c: Core, _ n: Int, _ group: CoreGroup) -> [Question] {
        c.ask.shuffled().prefix(n).map { a in
            let others = group.cores.filter { $0 != c && !c.near.contains($0.w) }.shuffled().prefix(2)
            return Question(core: c, en: a[0], tr: a[1], choices: ([c] + others).shuffled())
        }
    }
    init(_ core: Core, in group: CoreGroup, study: Study) {
        self.study = study; self.group = nil
        func ask(_ c: Core, _ n: Int) -> [Question] { Self.ask(c, n, group) }
        // Drawings that are being learned come before those not seen yet and those already known.
        let rest = group.cores.filter { $0 != core }.shuffled().sorted { (1..<Study.rounds).contains(study.coreCount($0.w)) && !(1..<Study.rounds).contains(study.coreCount($1.w)) }
        let own = ask(core, 4)
        var q = Array(own.prefix(1)), more = Array(own.dropFirst())
        for c in rest.prefix(5) { more += ask(c, 1) }
        q += more.shuffled()
        total = q.count; queue = q
    }
    var now: Question? { queue.first }
    var done: Int { total - queue.count }
    func pick(_ c: Core) {
        guard picked == nil, let q = now else { return }
        study.answerCore(q.core.w, right: c == q.core, firstTry: !q.again)
        if c == q.core, !q.again { right += 1 }
        picked = c
    }
    func next() {
        guard let c = picked, let q = now else { return }
        picked = nil; queue.removeFirst()
        if c != q.core { queue.append(Question(core: q.core, en: q.en, tr: q.tr, choices: q.choices.shuffled(), again: true)) }
    }
}
