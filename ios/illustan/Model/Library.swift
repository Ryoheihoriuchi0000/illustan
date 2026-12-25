import Foundation

struct Word: Decodable, Identifiable {
    let id: String
    let w: String, ip: String, kn: String, pos: String, ja: String, en: String, tr: String
    let o: Int, l: Int  // where its drawing sits in pics.txt; words that share a drawing share these
}

/// What goes with a drawing: the words under it, and the colors of its shapes ("line of the drawing:rrggbb" ...).
struct More: Decodable {
    var n: String?
    var a: Bool?  // the owner has approved the drawing
    var h: String?, c: String?  // the colors fit only the drawing with this hash
}

struct Book: Decodable, Identifiable {
    let id: String, exam: String, name: String, cover: String
    let words: [Int]
    var title: String { exam + " " + name }
}

/// Every word and picture. The files are made by ios/tools/data.js from the website.
final class Library {
    static let shared = Library()
    let words: [Word], books: [Book], pics: Data
    /// Where a book stands in its exam: 0 is the easiest.
    func level(_ b: Book) -> Int { books.filter { $0.exam == b.exam }.firstIndex { $0.id == b.id } ?? 0 }
    let index: [String: Int], exams: [String], more: [String: More]

    private struct File: Decodable { let words: [Word]; let books: [Book] }
    private init() {
        func url(_ n: String, _ e: String) -> URL { Bundle.main.url(forResource: n, withExtension: e)! }
        let f = try! JSONDecoder().decode(File.self, from: Data(contentsOf: url("words", "json")))
        words = f.words; books = f.books
        pics = try! Data(contentsOf: url("pics", "txt"), options: .mappedIfSafe)
        index = Dictionary(uniqueKeysWithValues: f.words.enumerated().map { ($1.id, $0) })
        more = (try? JSONDecoder().decode([String: More].self, from: Data(contentsOf: url("more", "json")))) ?? [:]
        var e: [String] = []
        for b in f.books where !e.contains(b.exam) { e.append(b.exam) }
        exams = e
    }
    func word(_ id: String) -> Word? { index[id].map { words[$0] } }
    func book(_ id: String) -> Book { books.first { $0.id == id } ?? books[0] }
    func words(of b: Book) -> [Word] { b.words.map { words[$0] } }
}
