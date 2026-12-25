import SwiftUI

struct BookListView: View {
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "単語帳") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("close") }
            ScrollViewReader { p in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(Library.shared.exams, id: \.self) { e in
                            Text(e).font(.system(size: 18, weight: .heavy)).padding(.top, 14).accessibilityAddTraits(.isHeader)
                            ForEach(Library.shared.books.filter { $0.exam == e }) { b in row(b).id(b.id) }
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 24)
                }
                .onAppear { if study.s.book != Library.shared.books.first?.id { p.scrollTo(study.s.book, anchor: .center) } }
            }
        }
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
    }
    private func row(_ b: Book) -> some View {
        let on = b.id == study.s.book, ok = study.learned(in: b)
        return Button { study.setBook(b.id); dismiss() } label: {
            HStack(spacing: 14) {
                BookCover(book: b)
                VStack(alignment: .leading, spacing: 7) {
                    Text(b.title).font(.system(size: 17, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    Bar(value: Double(ok) / Double(b.words.count), tint: .level(b))
                    Text("\(ok.formatted()) / \(b.words.count.formatted())").font(.system(size: 13)).foregroundStyle(Color.sub)
                }
                Image(systemName: "checkmark").font(.system(size: 18, weight: .heavy)).opacity(on ? 1 : 0)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Color.ink : Color(white: 0.8), lineWidth: on ? 3 : 2) }
            .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier("book-\(b.id)").accessibilityAddTraits(on ? .isSelected : [])
    }
}
