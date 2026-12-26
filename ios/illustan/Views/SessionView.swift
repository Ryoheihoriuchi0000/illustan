import SwiftUI

/// One run of questions: today's new words, three times each in changing forms, then the words to review, once each.
/// A missed word comes back at the end.
@MainActor @Observable
final class Session: Identifiable {
    enum Form { case example, picture, japanese }  // word and example → picture, word → picture, word → Japanese
    let id = UUID()
    let study: Study
    let reviewed: [String]
    private(set) var queue: [String] = []
    private(set) var total = 0
    private(set) var done = 0
    private(set) var form = Form.example
    private(set) var choices: [Word] = []
    private(set) var picked: String?  // only a wrong one: after a right one the next question comes at once
    private(set) var before: Word?  // the word just answered correctly
    private(set) var faded: Set<String> = []
    private var missed: Set<String> = []

    init(study: Study) {
        self.study = study
        reviewed = study.reviews
        var q: [String] = [], new = study.newLeft[...]
        // Ten words at a time, so that a word comes back while the user still has it in mind.
        while !new.isEmpty {
            let part = new.prefix(10); new = new.dropFirst(10)
            for r in 0..<Study.rounds {
                var turn = part.filter { Study.rounds - (study.stage($0) ?? 0) > r }
                if r > 0 { turn.shuffle() }
                if turn.count > 1, turn.first == q.last { turn.swapAt(turn.startIndex, turn.endIndex - 1) }
                q += turn
            }
        }
        queue = q + reviewed; total = queue.count
        #if DEBUG  // the test asks for this word first
        if let f = ProcessInfo.processInfo.environment["FIRST"], Library.shared.word(f) != nil, !queue.isEmpty { queue[0] = f }
        #endif
        prepare()
        #if DEBUG  // the picture on the App Store shows only drawings the owner has approved: "word,choice,choice,choice,choice"
        if let f = ProcessInfo.processInfo.environment["QUIZ"]?.split(separator: ",").map({ Library.shared.word(String($0)) }), f.count == 5, !f.contains(where: { $0 == nil }) {
            queue[0] = f[0]!.id; choices = f.dropFirst().compactMap { $0 }
        }
        #endif
    }
    var word: Word? { queue.first.flatMap { Library.shared.word($0) } }

    private func prepare() {
        picked = nil; faded = []
        guard let w = word else { choices = []; return }
        form = switch study.stage(w.id) { case 1: .picture; case 2: .japanese; default: .example }
        var o = [w]
        let l = Library.shared, near = l.index[w.id].map(l.confusing) ?? [], pool = study.book.words.shuffled()
        // Never offer a word that can be taken for the right one, nor a second picture that looks the same or means the same.
        func add(_ fits: (Int) -> Bool) {
            for i in pool where o.count < 4 && fits(i) {
                let c = l.words[i]
                if !o.contains(where: { Pictures.shared.key($0) == Pictures.shared.key(c) || $0.w == c.w || !Self.meanings($0).isDisjoint(with: Self.meanings(c)) }) { o.append(c) }
            }
        }
        if form == .japanese { add { !near.contains($0) && l.words[$0].pos == w.pos } }  // the kind of word must not give it away
        add { !near.contains($0) }
        add { _ in true }
        choices = o.shuffled()
    }
    private static func meanings(_ w: Word) -> Set<Substring> { Set(w.ja.split(separator: "、")) }
    func pick(_ c: Word) {
        guard picked == nil, let w = word else { return }
        let ok = c.id == w.id
        study.answer(w.id, right: ok, firstTry: !missed.contains(w.id))
        if ok { queue.removeFirst(); done += 1; before = w; prepare() } else { picked = c.id; missed.insert(w.id) }
    }
    /// From the page of a missed word to the next question.
    func next() {
        guard let w = word else { return }
        queue.removeFirst(); queue.append(w.id); before = nil
        prepare()
    }
    func skip() {
        guard let w = word else { return }
        study.skip(w.id)
        let n = queue.count
        queue.removeAll { $0 == w.id }; done += n - queue.count; before = nil
        prepare()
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
        Group {
            if let w = session.word {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        IconButton(name: "xmark", label: "閉じる") { dismiss() }.accessibilityIdentifier("close")
                        Bar(value: Double(session.done) / Double(session.total))
                        Text("\(session.done + 1) / \(session.total)").font(.system(size: 16, weight: .bold)).monospacedDigit().accessibilityIdentifier("count")
                    }
                    .padding(.leading, 10).padding(.trailing, 20).frame(height: 52)
                    if session.picked == nil {
                        before.frame(height: 20)
                        QuizView(session: session, word: w).id("\(w.id)-\(session.queue.count)-\(session.done)")
                    } else { answer(w) }
                }
            } else { FinishedView(session: session) }
        }
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }

    @ViewBuilder private var before: some View {
        HStack(spacing: 7) {
            Spacer(minLength: 0)
            if let b = session.before {
                Image(systemName: "circle").font(.system(size: 14, weight: .heavy))
                Text(verbatim: b.w).fontWeight(.heavy).layoutPriority(1)
                Text(b.ja)
            }
        }
        .font(.system(size: 15)).lineLimit(1).padding(.horizontal, 20)
        .accessibilityElement(children: .ignore).accessibilityLabel(session.before.map { "正解、\($0.w)、\($0.ja)" } ?? "")
        .accessibilityHidden(session.before == nil).accessibilityIdentifier("before")
    }
    private func answer(_ w: Word) -> some View {
        VStack(spacing: 0) {
            Label("不正解", systemImage: "xmark").font(.system(size: 19, weight: .heavy))
                .padding(.horizontal, 20).frame(height: 38)
                .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 3) }
                .accessibilityElement(children: .ignore).accessibilityLabel("不正解").accessibilityIdentifier("result")
            WordCard(word: w)
            Button("次へ") { session.next() }.buttonStyle(BigButton()).padding(.bottom, 12).accessibilityIdentifier("next")
        }
        .padding(.horizontal, 20)
    }
}

struct QuizView: View {
    let session: Session, word: Word
    @State private var ring = false  // the red circle on the right drawing, or the yellow answer, for a moment before the next question
    @Environment(Study.self) private var study

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 6)
            VStack(spacing: 4) {
                WordTitle(word: word, size: 42).multilineTextAlignment(.center).accessibilityIdentifier("word")
                Pron(word: word, side: .center)
                if session.form == .example {
                    marked(word.en, underline: true).font(.system(size: 20)).multilineTextAlignment(.center).lineSpacing(3)
                        .minimumScaleFactor(0.7).padding(.top, 10).environment(\.locale, Locale(identifier: "en")).accessibilityIdentifier("example")
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 12)
            if session.form == .japanese {
                VStack(spacing: 14) { ForEach(session.choices) { text($0) } }.frame(maxHeight: 340)
            } else { pictures }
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

    private var pictures: some View {
        GeometryReader { g in
            let z = min((g.size.width - 12) / 2, (g.size.height - 12) / 2)
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(0..<2) { r in GridRow { ForEach(0..<2) { c in tile(r * 2 + c, z) } } }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .frame(minHeight: 260, maxHeight: 362)
    }
    private func text(_ c: Word) -> some View {
        let off = session.faded.contains(c.id)
        return Button { pick(c) } label: {
            Text(c.ja).font(.system(size: 20, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                .padding(.horizontal, 14).frame(maxWidth: .infinity).frame(minHeight: 50, maxHeight: 72)
                .foregroundStyle(ring && c.id == word.id ? Color.onSun : Color.ink)
                .background(ring && c.id == word.id ? Color.sun : .white, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
                .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: nil)).disabled(off).opacity(off ? 0.15 : 1).accessibilityIdentifier("pic-\(c.id)")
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
