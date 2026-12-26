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
    private(set) var picked: String?  // the answer; the four drawings stay, with their words, until the user goes on
    private(set) var turn = 0  // every question is a new page, also when the same word comes twice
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
        picked = nil; faded = []; turn += 1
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
        study.answer(w.id, right: c.id == w.id, firstTry: !missed.contains(w.id))
        picked = c.id
        if c.id != w.id { missed.insert(w.id) }
    }
    /// From the answer to the next question.
    func next() {
        guard let p = picked, let w = word else { return }
        queue.removeFirst()
        if p == w.id { done += 1 } else { queue.append(w.id) }
        prepare()
    }
    func skip() {
        guard picked == nil, let w = word else { return }
        study.skip(w.id)
        let n = queue.count
        queue.removeAll { $0 == w.id }; done += n - queue.count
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
                    QuizView(session: session, word: w).id(session.turn)
                }
            } else { FinishedView(session: session) }
        }
        .background(Color.white).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }
}

/// A question, and in the same place its answer: the translation under the sentence, the word and its meaning under every drawing.
struct QuizView: View {
    let session: Session, word: Word
    @State private var ready = false  // a finger that is still on the screen after the answer must not turn the page
    @Environment(Study.self) private var study
    private var answered: Bool { session.picked != nil }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                WordTitle(word: word, size: 42).multilineTextAlignment(.center).accessibilityIdentifier("word")
                Pron(word: word, side: .center)
                // What comes with the answer has its place from the start, so that nothing jumps.
                marked(word.en, underline: true).font(.system(size: 20)).lineSpacing(3).minimumScaleFactor(0.7).padding(.top, 10)
                    .environment(\.locale, Locale(identifier: "en")).shown(answered || session.form == .example, id: "example")
                translation.shown(answered, id: "translation")
            }
            .multilineTextAlignment(.center).layoutPriority(1).padding(.top, 6)
            Spacer(minLength: 12)
            if session.form == .japanese {
                VStack(spacing: 14) { ForEach(session.choices) { text($0) } }.frame(maxHeight: 340)
            } else { pictures }
            Spacer(minLength: 12)
            ZStack {
                if answered {
                    Button("次へ") { session.next() }.buttonStyle(BigButton()).accessibilityIdentifier("next").transition(.opacity)
                } else {
                    HStack {
                        tool("checkmark", "習得済み", .learned) { session.skip() }.accessibilityIdentifier("skip")
                        tool("lightbulb", "ヒント", .hint) { withAnimation { session.hint() } }.accessibilityIdentifier("hint")
                        tool("speaker.wave.2.fill", "音声", .sound) { Speech.shared.say(word.w) }.accessibilityIdentifier("sound")
                    }
                    .transition(.opacity)
                }
            }
            .frame(height: 58).padding(.bottom, 12)
        }
        .padding(.horizontal, 20).contentShape(Rectangle())
        .onTapGesture { if answered, ready { Haptic.main.play(); session.next() } }
        .allowsHitTesting(!answered || ready)
        .onAppear { if study.s.sound { Speech.shared.say(word.w) } }
    }

    /// One line where a slightly smaller one is enough for it.
    private var translation: some View {
        let t = Text(word.tr).font(.system(size: 16, weight: .medium)).foregroundStyle(Color.sub)
        return ViewThatFits(in: .horizontal) {
            t.lineLimit(1)
            Text(word.tr).font(.system(size: 14, weight: .medium)).foregroundStyle(Color.sub).lineLimit(1)
            t.minimumScaleFactor(0.7)
        }
    }

    /// The tiles are as large as they can be with the words under them; before the answer the two rows stand close together.
    private var pictures: some View {
        GeometryReader { g in
            let z = min((g.size.width - 14) / 2, (g.size.height - 14 - 2 * Self.words) / 2, 175)
            VStack(spacing: 14) {
                ForEach(0..<2) { r in HStack(spacing: 14) { ForEach(0..<2) { c in tile(r * 2 + c, z) } } }
            }
            .frame(width: g.size.width)
        }
        .frame(minHeight: 280, maxHeight: 2 * 175 + 14 + 2 * Self.words)
    }
    private static let words: CGFloat = 46
    private func row(_ c: Word) -> Text {
        let ja = Text(verbatim: phrased(c.ja))
        guard answered else { return ja }
        return Text(verbatim: c.w + "\u{2002}").font(.system(size: 22, weight: .heavy)) + ja
    }
    private func text(_ c: Word) -> some View {
        let off = session.faded.contains(c.id) && !answered, right = answered && c.id == word.id, mark = right || c.id == session.picked
        return Button { pick(c) } label: {
            row(c).font(.system(size: 20, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                .padding(.horizontal, mark ? 66 : 14).frame(maxWidth: .infinity).frame(minHeight: 50, maxHeight: 72)
                .foregroundStyle(right ? Color.onSun : Color.ink)
                .background(right ? Color.sun : .white, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
                .overlay(alignment: .leading) {
                    if right { Circle().strokeBorder(Color.right, lineWidth: 7).frame(width: 46, height: 46).padding(.leading, 13) } else if mark {
                        Cross().stroke(Color.wrong, style: StrokeStyle(lineWidth: 6.5, lineCap: .round)).frame(width: 34, height: 34).padding(.leading, 19)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: nil)).disabled(off).allowsHitTesting(!answered).opacity(off ? 0.15 : 1)
        .accessibilityLabel(answered ? said(c) : c.ja).accessibilityIdentifier("pic-\(c.id)")
    }
    @ViewBuilder private func tile(_ i: Int, _ z: CGFloat) -> some View {
        if i < session.choices.count {
            let c = session.choices[i], off = session.faded.contains(c.id) && !answered, right = c.id == word.id
            Button { pick(c) } label: {
                VStack(spacing: 0) {
                    PictureView(word: c, side: z - 12).padding(6).card()
                        .overlay {
                            if answered, right { Circle().stroke(Color.right.opacity(0.62), lineWidth: z * 0.1).padding(z * 0.165) } else if c.id == session.picked {
                                Cross().stroke(Color.wrong.opacity(0.66), style: StrokeStyle(lineWidth: z * 0.1, lineCap: .round)).padding(z * 0.207)
                            }
                        }
                    if answered {
                        VStack(spacing: 0) {
                            Text(verbatim: c.w).font(.system(size: right ? 20 : 18, weight: .heavy))
                            Text(c.ja).font(.system(size: right ? 17 : 15, weight: right ? .heavy : .medium))
                        }
                        .lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(right ? Color.ink : Color.sub).padding(.top, 2).frame(width: z, height: Self.words, alignment: .top)
                    }
                }
            }
            .buttonStyle(Touch(feel: nil)).disabled(off).allowsHitTesting(!answered).opacity(off ? 0.15 : 1)
            .accessibilityLabel(answered ? said(c) : "絵 \(i + 1)").accessibilityIdentifier("pic-\(c.id)")
        } else { Color.clear.frame(width: z, height: z) }
    }
    private func said(_ c: Word) -> String { (c.id == word.id ? "正解、" : c.id == session.picked ? "不正解、" : "") + "\(c.w)、\(c.ja)" }
    private func pick(_ c: Word) {
        guard !answered else { return }
        let right = c.id == word.id
        (right ? Haptic.right : .wrong).play()
        withAnimation(.snappy(duration: 0.25)) { session.pick(c) }
        let said: String = right ? "正解" : "不正解"
        AccessibilityNotification.Announcement(said).post()
        Task { try? await Task.sleep(for: .seconds(0.4)); ready = true }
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
