import SwiftUI

struct HomeView: View {
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @State private var manage = false
    @State private var session: Session?
    @State private var books = false
    @State private var settings = false
    @State private var buy = false
    @AppStorage(Hello.key) private var name = ""
    @Environment(\.openURL) private var openURL

    var body: some View {
        let t = study.today, left = study.newLeft.count, reviews = study.reviews, done = left == 0 && reviews.isEmpty
        VStack(spacing: 0) {
            HStack {
                Hello(name: name)
                Spacer(minLength: 8)
                IconButton(name: "star.bubble", label: "レビューを書く", size: 20) { openURL(URL(string: "https://apps.apple.com/app/id6852232717?action=write-review")!) }
                    .padding(.trailing, -6).accessibilityIdentifier("review")
                // Black lines without Plus, filled with the accent color with it.
                IconButton(name: study.plus ? "crown.fill" : "crown", label: study.plus ? "Plusプラン、有効" : "Plusプラン", size: 20) { if !study.plus { buy = true } else if store.renews { manage = true } else { settings = true } }
                    .padding(.trailing, -6).accessibilityIdentifier("crown")
                IconButton(name: "gearshape", label: "設定") { settings = true }.padding(.trailing, -10)
            }
            .frame(height: 50)
            Button { books = true } label: { bookCard }.buttonStyle(Touch()).accessibilityIdentifier("book")
            Text("今日の\(t.ids.count)語　覚えた \(t.done.count)").font(.system(size: 14, weight: .bold)).padding(.top, 12).padding(.bottom, 9)
                .accessibilityIdentifier("today")
            TodayRing(side: study.side, learned: study.learned(in: study.book), total: study.book.words.count, tint: .level(study.book))
                .frame(maxHeight: 330).layoutPriority(-1)
            Spacer(minLength: 10)
            HStack(spacing: 0) {
                count("新しい単語", left)
                Rectangle().fill(Color.line).frame(width: 2)
                count("復習", reviews.count)
            }
            .frame(height: 62).padding(.vertical, 9)
            .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 2) }
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
            Button(done ? (study.hasMore ? "次の\(study.perDay)語" : "全部覚えた") : "学習開始") {
                if done, study.needsPlus { buy = true; return }
                if done { study.addMore() }
                session = Session(study: study)
            }
            .buttonStyle(BigButton()).disabled(done && !study.hasMore).padding(.vertical, 16).accessibilityIdentifier("start")
        }
        .padding(.horizontal, 20)
        .fullScreenCover(item: $session) { SessionView(session: $0) }
        .fullScreenCover(isPresented: $buy) { PlusView() }
        .fullScreenCover(isPresented: $books) { BooksView() }
        .sheet(isPresented: $settings) { SettingsView() }
        .manageSubscriptionsSheet(isPresented: $manage)
        .onAppear { study.refreshDay() }
    }

    private var bookCard: some View {
        HStack(spacing: 14) {
            BookCover(book: study.book)
            VStack(alignment: .leading, spacing: 1) {
                Text("単語帳").font(.system(size: 13)).foregroundStyle(Color.sub)
                Text(study.book.title).font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            Text("変更").font(.system(size: 14, weight: .bold)).padding(.horizontal, 13).padding(.vertical, 6)
                .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2) }
        }
        .padding(.horizontal, 14).padding(.vertical, 12).card()
        .contentShape(Rectangle())
    }
    private func count(_ t: String, _ n: Int) -> some View {
        VStack(spacing: 0) {
            Text(t).font(.system(size: 13)).foregroundStyle(Color.sub)
            Text("\(n)").font(.system(size: 34, weight: .bold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }
}

/// The ring in the middle, with today's pictures on both sides; those of the next day are pale. The more words, the smaller the pictures.
struct TodayRing: View {
    let side: Study.Side, learned: Int, total: Int, tint: Color

    var body: some View {
        GeometryReader { g in
            let ring = min(172, g.size.width * 0.5, g.size.height), wide = (g.size.width - ring) / 2 - 9
            let ids = side.ids, k = (ids.count + 1) / 2
            HStack(spacing: 0) {
                pictures(Array(ids.prefix(k)), of: k, CGSize(width: wide, height: g.size.height)).frame(width: wide, alignment: .leading)
                Spacer(minLength: 0)
                circle(ring)
                Spacer(minLength: 0)
                pictures(Array(ids.dropFirst(k)), of: k, CGSize(width: wide, height: g.size.height)).frame(width: wide, alignment: .trailing)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }

    private func circle(_ d: CGFloat) -> some View {
        ZStack {
            Circle().stroke(Color.track, lineWidth: d * 0.09)
            ForEach([true, false], id: \.self) { frame in
                Circle().trim(from: 0, to: total > 0 ? Double(learned) / Double(total) : 0)
                    .stroke(frame ? Color.ink : tint, style: StrokeStyle(lineWidth: d * 0.09 - (frame ? 0 : 5), lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .opacity(learned > 0 ? 1 : 0)
            VStack(spacing: 0) {
                Text("覚えた単語").font(.system(size: 13)).foregroundStyle(Color.sub)
                Text("\(learned)").font(.system(size: 40, weight: .heavy)).monospacedDigit().minimumScaleFactor(0.5)
                Text("/ \(total.formatted())").font(.system(size: 15, weight: .bold))
            }
            .lineLimit(1).padding(d * 0.13)
        }
        .padding(d * 0.045).frame(width: d, height: d).accessibilityElement(children: .combine)
    }

    static func fit(_ n: Int, _ s: CGSize) -> (size: CGFloat, cols: Int, gap: CGFloat) {
        var best: (size: CGFloat, cols: Int, gap: CGFloat) = (0, 1, 4)
        for c in 1...14 {
            let gap: CGFloat = c < 2 ? 5 : c < 3 ? 4 : 3, rows = (max(n, 1) + c - 1) / c
            let z = min((s.width - gap * CGFloat(c - 1)) / CGFloat(c), (s.height - gap * CGFloat(rows - 1)) / CGFloat(rows)).rounded(.down)
            if z > best.size { best = (z, c, gap) }
        }
        return best
    }

    private func pictures(_ ids: [String], of n: Int, _ s: CGSize) -> some View {
        let f = Self.fit(n, s), z = min(f.size, 64), line: CGFloat = z > 45 ? 2 : z > 24 ? 1.5 : 1
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(z), spacing: f.gap), count: f.cols), alignment: .leading, spacing: f.gap) {
            ForEach(ids, id: \.self) { id in
                if let w = Library.shared.word(id) {
                    PictureView(word: w, side: z, learned: side.done.contains(id))
                        .clipShape(RoundedRectangle(cornerRadius: z / 6))
                        .overlay { RoundedRectangle(cornerRadius: z / 6).strokeBorder(Color.ink, lineWidth: line) }.opacity(side.next.contains(id) ? 0.35 : 1)
                }
            }
        }
        .frame(width: z * CGFloat(f.cols) + f.gap * CGFloat(f.cols - 1))
        .accessibilityHidden(true)
    }
}
