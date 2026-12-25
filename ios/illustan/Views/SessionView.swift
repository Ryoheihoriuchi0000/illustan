import SwiftUI

/// One run of questions: today's new words, then the words to review. A missed word comes back at the end.
@MainActor @Observable
final class Session: Identifiable {
    let id = UUID()
    let study: Study
    private(set) var queue: [String]
    private(set) var total: Int
    private(set) var done = 0
    private(set) var choices: [Word] = []
    private(set) var picked: String?
    private(set) var faded: Set<String> = []
    private var missed: Set<String> = []

    init(study: Study) {
        self.study = study
        let q = study.newLeft + study.reviews
        queue = q; total = q.count
        prepare()
        #if DEBUG  // the picture on the App Store shows only drawings the owner has approved: "word,choice,choice,choice,choice"
        if let f = ProcessInfo.processInfo.environment["QUIZ"]?.split(separator: ",").map({ Library.shared.word(String($0)) }), f.count == 5, !f.contains(where: { $0 == nil }) {
            queue[0] = f[0]!.id; choices = f.dropFirst().compactMap { $0 }
        }
        #endif
    }
    var word: Word? { queue.first.flatMap { Library.shared.word($0) } }
    var right: Bool { picked == word?.id }

    private func prepare() {
        picked = nil; faded = []
        guard let w = word else { choices = []; return }
        var o = [w], tries = 0
        let pool = study.book.words
        // Never offer a second picture that looks the same or means the same.
        while o.count < 4, tries < 400 {
            tries += 1
            let c = Library.shared.words[pool.randomElement()!]
            if !o.contains(where: { Pictures.shared.key($0) == Pictures.shared.key(c) || $0.ja == c.ja || $0.w == c.w }) { o.append(c) }
        }
        choices = o.shuffled()
    }
    func pick(_ c: Word) {
        guard picked == nil, let w = word else { return }
        picked = c.id
        study.answer(w.id, right: right, firstTry: !missed.contains(w.id))
        if !right { missed.insert(w.id) }
    }
    func next() {
        guard let w = word else { return }
        let ok = right  // read before the word leaves the queue
        queue.removeFirst()
        if ok { done += 1 } else { queue.append(w.id) }
        prepare()
    }
    func skip() {
        guard let w = word else { return }
        study.skip(w.id); queue.removeFirst(); done += 1; prepare()
    }
    func hint() {
        guard let w = word, faded.isEmpty else { return }
        faded = Set(choices.filter { $0.id != w.id }.shuffled().prefix(2).map(\.id))
    }
}

struct SessionView: View {
    let session: Session
    @Environment(\.dismiss) private var dismiss
    @Environment(Study.self) private var study

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                IconButton(name: "xmark", label: "閉じる") { dismiss() }.accessibilityIdentifier("close")
                Bar(value: session.total > 0 ? Double(session.done) / Double(session.total) : 1)
                Text("\(min(session.done + (session.word == nil ? 0 : 1), session.total)) / \(session.total)").font(.system(size: 16, weight: .bold)).monospacedDigit().accessibilityIdentifier("count")
            }
            .padding(.leading, 10).padding(.trailing, 20).frame(height: 52)
            if let w = session.word {
                if session.picked == nil { QuizView(session: session, word: w).id("\(w.id)-\(session.queue.count)-\(session.done)") } else { answer(w) }
            } else { finished }
        }
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }

    private func answer(_ w: Word) -> some View {
        VStack(spacing: 0) {
            Label(session.right ? "正解" : "不正解", systemImage: session.right ? "checkmark" : "xmark")
                .font(.system(size: 19, weight: .heavy)).foregroundStyle(session.right ? .white : Color.ink)
                .padding(.horizontal, 20).frame(height: 38)
                .background(session.right ? Color.ink : .white, in: Capsule())
                .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 3) }
                .accessibilityElement(children: .ignore).accessibilityLabel(session.right ? "正解" : "不正解")
                .accessibilityIdentifier("result")
            WordCard(word: w)
            Button("次へ") { session.next() }.buttonStyle(BigButton()).padding(.bottom, 12).accessibilityIdentifier("next")
        }
        .padding(.horizontal, 20)
    }

    private var finished: some View {
        VStack(spacing: 0) {
            Spacer()
            Text("今日の学習完了").font(.system(size: 26, weight: .heavy))
            Text("今日覚えた単語 \(study.today.done.count)").font(.system(size: 17, weight: .bold)).padding(.top, 8)
            TodayRing(today: study.today, learned: study.learned(in: study.book), total: study.book.words.count).frame(height: 290).padding(.top, 26)
            Spacer()
            Button("ホームに戻る") { dismiss() }.buttonStyle(BigButton()).padding(.bottom, 12).accessibilityIdentifier("finish")
        }
        .padding(.horizontal, 20)
        .task { try? await Task.sleep(for: .seconds(0.25)); if !Task.isCancelled { Haptic.done.play() } }  // after the button that led here
    }
}

struct QuizView: View {
    let session: Session, word: Word
    @State private var ring = false  // the red circle on the right drawing, for a moment before the answer page
    @Environment(Study.self) private var study

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 6)
            VStack(spacing: 4) {
                WordTitle(word: word, size: 42).multilineTextAlignment(.center).accessibilityIdentifier("word")
                Pron(word: word, side: .center)
                marked(word.en, underline: true).font(.system(size: 20)).multilineTextAlignment(.center).lineSpacing(3)
                    .minimumScaleFactor(0.7).padding(.top, 10).environment(\.locale, Locale(identifier: "en"))
            }
            .layoutPriority(1)
            Spacer(minLength: 12)
            GeometryReader { g in
                let z = min((g.size.width - 12) / 2, (g.size.height - 12) / 2)
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    ForEach(0..<2) { r in GridRow { ForEach(0..<2) { c in tile(r * 2 + c, z) } } }
                }
                .frame(width: g.size.width, height: g.size.height)
            }
            .frame(minHeight: 260, maxHeight: 362)
            Spacer(minLength: 12)
            HStack {
                tool("checkmark", "習得済み", .learned) { session.skip() }.accessibilityIdentifier("skip")
                tool("lightbulb", "ヒント", .hint) { withAnimation { session.hint() } }.accessibilityIdentifier("hint")
                tool("speaker.wave.2.fill", "音声", .sound) { Speech.shared.say(word.w) }.accessibilityIdentifier("sound")
            }
            .padding(.bottom, 10)
        }
        .padding(.horizontal, 20).allowsHitTesting(!ring)
        .onAppear { if study.s.sound { Speech.shared.say(word.w) } }
    }

    @ViewBuilder private func tile(_ i: Int, _ z: CGFloat) -> some View {
        if i < session.choices.count {
            let c = session.choices[i], off = session.faded.contains(c.id)
            Button { pick(c) } label: {
                PictureView(word: c, side: z - 12).padding(6).card()
                    .overlay { if ring, c.id == word.id { Circle().stroke(Color(red: 0.9, green: 0.1, blue: 0.15).opacity(0.6), lineWidth: z * 0.1).padding(z * 0.13) } }
            }
            .buttonStyle(Touch(feel: nil)).disabled(off).opacity(off ? 0.15 : 1)
            .accessibilityLabel("絵 \(i + 1)").accessibilityIdentifier("pic-\(c.id)")
        } else { Color.clear.frame(width: z, height: z) }
    }
    private func pick(_ c: Word) {
        guard c.id == word.id else { Haptic.wrong.play(); return session.pick(c) }
        ring = true; Haptic.right.play()
        var wait = 0.6
        #if DEBUG  // long enough for the UI test to take a picture
        if ProcessInfo.processInfo.environment["HOLD"] != nil { wait = 5 }
        #endif
        Task { try? await Task.sleep(for: .seconds(wait)); session.pick(c) }
    }
    private func tool(_ icon: String, _ t: String, _ feel: Haptic, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 23, weight: .bold)).frame(height: 28)
                Text(t).font(.system(size: 13)).foregroundStyle(Color.sub)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: feel))
    }
}

/// The large picture with everything about the word; used after a question and from the word list.
struct WordCard: View {
    let word: Word
    @Environment(Study.self) private var study

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GeometryReader { g in
                let z = min(290, g.size.width, g.size.height)
                PictureView(word: word, side: z - 6).padding(3).clipShape(RoundedRectangle(cornerRadius: 18)).card(18)
                    .frame(width: g.size.width, height: g.size.height)
            }
            .frame(minHeight: 150, maxHeight: 300).padding(.vertical, 12).accessibilityHidden(true)
            if let n = Pictures.shared.note(word) {
                Text(n.split(separator: "|").map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: "　")).accessibilityLabel(n.replacingOccurrences(of: "|", with: "、"))
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity).padding(.top, -4).padding(.bottom, 10).accessibilityIdentifier("note")
            }
            HStack(alignment: .center, spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    WordTitle(word: word, size: 40)
                    Pron(word: word)
                }
                Spacer(minLength: 4)
                IconButton(name: "speaker.wave.2.fill", label: "音声", size: 24, feel: .sound) { Speech.shared.say(word.w) }
                IconButton(name: study.mark(word.id).star ? "star.fill" : "star", label: study.mark(word.id).star ? "星を外す" : "星を付ける", size: 24, feel: study.mark(word.id).star ? .back : .star) { study.toggleStar(word.id) }
                    .padding(.trailing, -8).accessibilityIdentifier("star")
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(word.pos).font(.system(size: 14, weight: .bold)).padding(.horizontal, 6).padding(.vertical, 1)
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.ink, lineWidth: 2) }
                Text(word.ja).font(.system(size: 22, weight: .heavy)).minimumScaleFactor(0.7)
            }
            .padding(.top, 10).padding(.bottom, 9)
            Rectangle().fill(Color.line).frame(height: 2)
            Button { Speech.shared.say(word.en) } label: {
                VStack(alignment: .leading, spacing: 5) {
                    marked(word.en, underline: true).font(.system(size: 18))
                    Text(word.tr).font(.system(size: 15)).foregroundStyle(Color.sub)
                }
                .multilineTextAlignment(.leading).padding(.top, 10).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(Touch(feel: .sound)).accessibilityHint("例文を読み上げる")
            Spacer(minLength: 16)
        }
    }
}
