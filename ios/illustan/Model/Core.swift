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

/// Nine questions: four about the chosen drawing, five about others of its group. A missed one comes back at the end.
@MainActor @Observable
final class CoreQuiz: Identifiable {
    struct Question: Identifiable { let id = UUID(); let core: Core, en: String, tr: String, choices: [Core]; var again = false }
    let id = UUID()
    let total: Int
    private(set) var queue: [Question] = []
    private(set) var right = 0  // at the first try
    private(set) var picked: Core?  // the answer; the drawings stay until the user goes on
    private let study: Study

    init(_ core: Core, in group: CoreGroup, study: Study) {
        self.study = study
        func ask(_ c: Core, _ n: Int) -> [Question] {
            c.ask.shuffled().prefix(n).map { a in
                let others = group.cores.filter { $0 != c && !c.near.contains($0.w) }.shuffled().prefix(2)
                return Question(core: c, en: a[0], tr: a[1], choices: ([c] + others).shuffled())
            }
        }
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
