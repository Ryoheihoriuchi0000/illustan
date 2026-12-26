import SwiftUI

/// Two pages: the books on their shelf, and the plan for the one picked. Nothing changes before "決定".
struct BooksView: View {
    var plan = false  // opens at the plan
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var page: Int?
    @State private var picked: Book?
    @State private var n: Int?
    @State private var buy = false

    var body: some View {
        let now = page ?? (plan ? 1 : 0), book = picked ?? study.book, words = n ?? study.perDay
        VStack(spacing: 0) {
            PageHead(title: "単語帳") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("back") } right: { EmptyView() }
            HStack(spacing: 0) { tab("単語帳選択", 0, now); tab("単語学習計画", 1, now) }
                .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2).zIndex(-1) }.padding(.horizontal, 20)
            if now == 0 {
                Shelf(now: book) { picked = $0; withAnimation(.snappy(duration: 0.25)) { page = 1 } }.transition(.move(edge: .leading))
            } else {
                VStack(spacing: 16) {
                    card(book)
                    Wheels(left: book.words.count - study.learned(in: book), n: Binding(get: { words }, set: { n = $0 })).id(book.id)
                    Spacer(minLength: 0)
                    Button("決定") { if !study.plus, words > Study.freeLimit, words != study.perDay { buy = true } else { set() } }
                        .buttonStyle(BigButton()).accessibilityIdentifier("set")
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 12).transition(.move(edge: .trailing))
            }
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .fullScreenCover(isPresented: $buy, onDismiss: { if study.plus { set() } }) { PlusView() }
    }
    private func set() {
        if let picked, picked.id != study.s.book { study.setBook(picked.id) }
        if let n, n != study.perDay { study.setPerDay(n) }
        dismiss()
    }
    private func tab(_ t: String, _ i: Int, _ now: Int) -> some View {
        Button { withAnimation(.snappy(duration: 0.25)) { page = i } } label: {
            Text(t).font(.system(size: 16, weight: .bold)).foregroundStyle(i == now ? Color.ink : Color.sub).frame(maxWidth: .infinity).frame(height: 44)
                .overlay(alignment: .bottom) { if i == now { Rectangle().fill(Color.sun).frame(height: 4) } }.contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityAddTraits(i == now ? .isSelected : []).accessibilityIdentifier("books-\(i)")
    }
    private func card(_ b: Book) -> some View {
        let ok = study.learned(in: b), all = b.words.count
        return HStack(spacing: 16) {
            BigCover(book: b, count: false).frame(width: 104)
            VStack(alignment: .leading, spacing: 6) {
                Text("レベル \(Library.shared.level(b) + 1)")
                Text("単語数 \(all.formatted())")
                Bar(value: Double(ok) / Double(all), tint: .level(b)).padding(.top, 3)
                HStack { Text("覚えた"); Spacer(minLength: 4); Text("\(ok.formatted()) / \(all.formatted())") }.font(.system(size: 13)).foregroundStyle(Color.sub)
            }
            .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(14).card(18)
    }
}

/// All books, three beside each other, exam after exam.
private struct Shelf: View {
    let now: Book, pick: (Book) -> Void
    @Environment(Study.self) private var study
    var body: some View {
        ScrollViewReader { p in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(Library.shared.exams.enumerated()), id: \.element) { i, e in
                        HStack(spacing: 8) {
                            Capsule().fill(Color.sun).overlay { Capsule().strokeBorder(Color.ink, lineWidth: 1.5) }.frame(width: 7, height: 22)
                            Text(verbatim: "\(i + 1). \(e)").font(.system(size: 18, weight: .heavy)).accessibilityLabel(e).accessibilityAddTraits(.isHeader)
                        }
                        .padding(.top, 24).padding(.bottom, 14)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96, maximum: 124), spacing: 12, alignment: .top)], alignment: .leading, spacing: 16) {
                            ForEach(Library.shared.books.filter { $0.exam == e }) { b in
                                Button { pick(b) } label: { BigCover(book: b, count: true, now: b.id == now.id, current: b.id == study.s.book, ok: study.learned(in: b)) }
                                    .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier("book-\(b.id)").accessibilityAddTraits(b.id == now.id ? .isSelected : []).id(b.id)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .onAppear { if now.id != Library.shared.books.first?.id { p.scrollTo(now.id, anchor: .center) } }
        }
    }
}

/// The front of a book: its exam, its level, and how far the user is. Books nobody has opened yet are paler.
struct BigCover: View {
    let book: Book, count: Bool
    var now = false, current = false, ok = 0
    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 5, bottomTrailingRadius: 11, topTrailingRadius: 11), open = !count || current || ok > 0
        Color.level(book).opacity(open ? 1 : 0.45).background(Color.white)
            .aspectRatio(104 / 144, contentMode: .fit)
            .overlay(alignment: .bottomTrailing) {
                Text(verbatim: book.mark).font(.system(size: 78, weight: .black, design: .rounded)).foregroundStyle(.white.opacity(0.5)).padding(.trailing, 6).padding(.bottom, -12)
            }
            .overlay(alignment: .leading) { Rectangle().fill(Color.ink).frame(width: 2).padding(.leading, 9) }
            .overlay {
                VStack(spacing: 2) {
                    ForEach(Array(book.lines.enumerated()), id: \.offset) { i, t in
                        Text(verbatim: t).font(.system(size: t.hasPrefix("(") ? 11 : 15, weight: t.hasPrefix("(") ? .bold : .heavy)).lineLimit(1).minimumScaleFactor(0.55)
                    }
                    Spacer(minLength: 0)
                    if count {
                        if open { Bar(value: Double(ok) / Double(book.words.count), tint: .white).padding(.bottom, 3) }
                        Text(verbatim: open ? "\(ok.formatted()) / \(book.words.count.formatted())" : "\(book.words.count.formatted())語").font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .foregroundStyle(Color.ink).padding(.leading, 15).padding(.trailing, 6).padding(.top, 24).padding(.bottom, 10)
            }
            .overlay(alignment: .topTrailing) {
                if current, count {
                    Text("学習中").font(.system(size: 10, weight: .heavy)).foregroundStyle(Color.onSun).padding(.horizontal, 6).frame(height: 18)
                        .background(Color.sun, in: UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6)).padding(.trailing, 12).padding(.top, 2)
                }
            }
            .clipShape(shape).environment(\.colorScheme, .light).overlay { shape.strokeBorder(Color.ink, lineWidth: now && count ? 4 : 2.5) }.contentShape(shape)
            .accessibilityElement(children: .ignore).accessibilityLabel(book.lines.joined(separator: "、") + (current ? "、学習中" : "")).accessibilityValue("覚えた \(ok) / \(book.words.count)")
    }
}

extension Book {
    /// The large number in the corner: the grade of 英検, the level of the others.
    var mark: String { exam == "英検" ? String(name.first(where: \.isNumber) ?? "1") : "\(Library.shared.level(self) + 1)" }
    /// What stands on the front. TOEFL has had a new scale since 2026, so the points of the old one (0–120, the table of ETS) stand under it.
    var lines: [String] {
        switch exam {
        case "TOEFL": [exam, name] + (["toefl/3": "(旧45〜60点目安)", "toefl/4": "(旧70〜85点目安)"][id].map { [$0] } ?? [])
        case "英検": [exam, name]
        default: [exam, "Level\(Library.shared.level(self) + 1)", name]
        }
    }
}

/// New words a day and the days until all are learned. Both numbers grow downwards, so turning one turns the other the opposite way.
private struct Wheels: View {
    let left: Int
    @Binding var n: Int
    @Environment(Study.self) private var study
    @State private var words: Int?
    @State private var days: Int?
    @State private var hand = 0  // 1 or 2: the wheel the user turns
    private static let steps = Array(stride(from: 5, through: 100, by: 5))
    private let row: CGFloat = 60
    private func time(_ n: Int) -> Int { (left + n - 1) / n }

    var body: some View {
        let w = words ?? n, d = days ?? time(n)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("1日の単語数").frame(maxWidth: .infinity)
                Text("完了までの日数").frame(maxWidth: .infinity)
            }
            .font(.system(size: 14, weight: .bold)).frame(height: 44)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
            GeometryReader { g in
                ZStack {
                    Rectangle().fill(Color.ink).frame(height: row + 6)
                    HStack(spacing: 0) {
                        wheel(1, Self.steps, $words, w, g.size.height) { x, far in
                            Text("\(x)語").overlay {
                                if !study.plus, x > Study.freeLimit {
                                    Image(systemName: "lock.fill").font(.system(size: far == 0 ? 19 : 15, weight: .bold)).offset(x: far == 0 ? 52 : 42).accessibilityLabel("Plus")
                                }
                            }
                        }
                        wheel(2, Array(time(100)...time(5)), $days, d, g.size.height) { x, _ in Text("\(x.formatted())日") }
                    }
                }
            }
            .frame(minHeight: row * 3, maxHeight: row * 5).padding(.vertical, 8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18)).card(18)
        .onAppear { words = n; days = time(n) }
        .onChange(of: words) { old, new in
            guard hand == 1, let new, old != nil else { return }
            Haptic.pick.play(); n = new; withAnimation(.snappy(duration: 0.2)) { days = time(new) }
        }
        .onChange(of: days) { old, new in
            guard hand == 2, let new, old != nil else { return }
            Haptic.pick.play()
            let fit = Self.steps.first { time($0) <= new } ?? 100
            if fit != n { n = fit; withAnimation(.snappy(duration: 0.2)) { words = fit } }
        }
    }
    private func wheel<T: View>(_ side: Int, _ all: [Int], _ at: Binding<Int?>, _ now: Int, _ h: CGFloat, @ViewBuilder _ text: @escaping (Int, Int) -> T) -> some View {
        let step = side == 1 ? 5 : 1
        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(all, id: \.self) { x in
                    let far = abs(x - now) / step
                    text(x, far).frame(maxWidth: .infinity)
                        .font(.system(size: far == 0 ? 28 : far == 1 ? 21 : 18, weight: far == 0 ? .heavy : .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        .foregroundStyle(far == 0 ? Color.paper : far == 1 ? .hint : .far)
                        .frame(height: row).contentShape(Rectangle())
                        .onTapGesture { hand = side; withAnimation { at.wrappedValue = x } }
                        .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton).accessibilityIdentifier((side == 1 ? "n-" : "d-") + "\(x)")
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: at, anchor: .center).scrollTargetBehavior(.viewAligned)
        .contentMargins(.vertical, max(0, (h - row) / 2), for: .scrollContent).scrollIndicators(.hidden)
        .onScrollPhaseChange { _, p in
            if p == .tracking || p == .interacting { hand = side }
            if p == .idle, hand == side {
                hand = 0
                if side == 2, days != time(n) { withAnimation(.snappy(duration: 0.2)) { days = time(n) } }  // the days this many words really take
            }
        }
    }
}
