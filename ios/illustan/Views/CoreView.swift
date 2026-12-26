import SwiftUI

/// The tab "コア": the drawings of one group side by side.
struct CoreListView: View {
    @Environment(Study.self) private var study
    @State private var group = 0
    @State private var open: Core?
    @State private var quiz: CoreQuiz?
    private let groups = CoreGroup.all

    var body: some View {
        let g = groups[group]
        VStack(spacing: 0) {
            HStack { Text("コア").font(.system(size: 24, weight: .bold)).accessibilityAddTraits(.isHeader); Spacer() }.frame(height: 48).padding(.horizontal, 20)
            ScrollViewReader { bar in
                ScrollView(.horizontal) {
                    HStack(spacing: 7) {
                        ForEach(Array(groups.enumerated()), id: \.offset) { i, x in
                            Button { group = i; withAnimation { bar.scrollTo(i, anchor: .center) } } label: {
                                Text(x.name).font(.system(size: 14, weight: .heavy)).foregroundStyle(i == group ? Color.onSun : Color.ink)
                                    .padding(.horizontal, 13).frame(height: 34).background(i == group ? Color.sun : .paper, in: Capsule())
                                    .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2.5) }.contentShape(Capsule())
                            }
                            .buttonStyle(Touch(feel: .pick)).accessibilityAddTraits(i == group ? .isSelected : []).accessibilityIdentifier("core-group-\(i)").id(i)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollIndicators(.hidden).frame(height: 38).clipped()  // without this the row runs on under the clock at the side of the folding phone
            }
            ScrollView {
                LazyVGrid(columns: coreColumns, spacing: 14) {
                    ForEach(g.cores) { c in
                        Button { open = c } label: { CoreTile(title: Text(verbatim: c.w), under: c.ja) { CoreArt(p: c.p, side: $0) } }
                            .buttonStyle(Touch()).accessibilityIdentifier("core-\(c.w)")
                    }
                }
                .padding(.top, 14).padding(.bottom, 20)
            }
            .padding(.horizontal, 20).id(group)
            .safeAreaInset(edge: .bottom, spacing: 0) {  // the drawings go on under it and fade out
                Button("クイズ") { quiz = CoreQuiz(group: g, study: study) }.buttonStyle(BigButton()).padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 12).accessibilityIdentifier("core-quiz-all")
                    .background { LinearGradient(stops: [.init(color: .paper.opacity(0), location: 0), .init(color: .paper, location: 0.2)], startPoint: .top, endPoint: .bottom).ignoresSafeArea(edges: .bottom) }
            }
        }
        .fullScreenCover(item: $open) { CorePage(core: $0, group: g) }
        .fullScreenCover(item: $quiz) { CoreQuizView(quiz: $0) }
    }
}

private let coreColumns = [GridItem(.adaptive(minimum: 96, maximum: 150), spacing: 11, alignment: .top)]

/// A drawing in a black frame with one or two lines under it.
struct CoreTile<P: View>: View {
    let title: Text, under: String
    var done = false
    @ViewBuilder let picture: (CGFloat) -> P
    var body: some View {
        VStack(spacing: 3) {
            GeometryReader { g in picture(g.size.width - 16).padding(8) }
                .aspectRatio(1, contentMode: .fit).background(Color.art).clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 2.5) }
                .overlay(alignment: .topTrailing) {
                    if done { Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(Color.paper).frame(width: 22, height: 22).background(Color.ink, in: Circle()).padding(6) }
                }
                .padding(.bottom, 2)
            title.font(.system(size: 16, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
            Text(verbatim: phrased(under)).accessibilityLabel(under).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.sub).lineLimit(2).minimumScaleFactor(0.85)
        }
        .multilineTextAlignment(.center).contentShape(Rectangle())
        .accessibilityElement(children: .combine).accessibilityValue(done ? "覚えた" : "")
    }
}

// MARK: the marker behind the word of the drawing inside a phrase
private struct Marked: TextAttribute {}
private struct Marker: TextRenderer {
    let color: Color
    func draw(layout: Text.Layout, in c: inout GraphicsContext) {
        for line in layout {
            for run in line {
                if run[Marked.self] != nil {
                    let r = run.typographicBounds.rect
                    c.fill(Path(CGRect(x: r.minX, y: r.maxY - r.height * 0.45, width: r.width, height: r.height * 0.4)), with: .color(color))
                }
                c.draw(run)
            }
        }
    }
}
/// "take a day off" with the marker under "off", "transport" with it under "trans".
private func phrase(_ s: String, _ core: Core) -> Text {
    let key = core.w.replacingOccurrences(of: "-", with: "")
    var at: Range<String.Index>?
    if core.isPart { at = core.w.hasPrefix("-") ? s.range(of: key, options: [.backwards, .caseInsensitive]) : s.range(of: key, options: .caseInsensitive) } else {
        var from = s.startIndex
        while let r = s.range(of: key, options: .caseInsensitive, range: from..<s.endIndex) {
            if (r.lowerBound == s.startIndex || s[s.index(before: r.lowerBound)] == " ") && (r.upperBound == s.endIndex || s[r.upperBound] == " ") { at = r; break }
            from = r.upperBound
        }
    }
    guard let r = at else { return Text(verbatim: s) }
    return Text(verbatim: String(s[..<r.lowerBound])) + Text(verbatim: String(s[r])).customAttribute(Marked()) + Text(verbatim: String(s[r.upperBound...]))
}

/// One drawing, large, and everything that comes from it.
struct CorePage: View {
    let core: Core, group: CoreGroup
    @Environment(\.dismiss) private var dismiss
    @Environment(Study.self) private var study
    @State private var word: Word?
    @State private var item: Core.Item?
    @State private var quiz: CoreQuiz?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                IconButton(name: "chevron.left", label: "戻る") { dismiss() }.accessibilityIdentifier("core-back")
                Text(verbatim: core.w).font(.system(size: 32, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if !core.isPart { IconButton(name: "speaker.wave.2.fill", label: "音声", size: 24, feel: .sound) { Speech.shared.say(core.w) } }
            }
            .padding(.leading, 6).padding(.trailing, 12).frame(height: 52)
            ScrollView {
                VStack(spacing: 0) {
                    CoreArt(p: core.p, side: 172).padding(17).card(26, on: .art).padding(.top, 8).accessibilityHidden(true)
                    Text(core.ja).font(.system(size: 20, weight: .heavy)).padding(.top, 11).padding(.bottom, 18)
                    if let ex = core.ex { sentences(ex) }
                    if core.isPart { rows } else { tiles }
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            Button("クイズ") { quiz = CoreQuiz(core, in: group, study: study) }.buttonStyle(BigButton()).padding(.horizontal, 20).padding(.vertical, 12).accessibilityIdentifier("core-quiz")
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .sheet(item: $word) { WordSheet(word: $0) }
        .sheet(isPresented: Binding { item != nil } set: { if !$0 { item = nil } }) { if let i = item { CoreItemSheet(item: i, core: core) } }
        .fullScreenCover(item: $quiz) { CoreQuizView(quiz: $0) }
        .onAppear { if !core.isPart, study.s.sound { Speech.shared.say(core.w) } }
        .onDisappear { Speech.shared.stop() }
    }

    private func sentences(_ ex: [[String]]) -> some View {
        VStack(spacing: 0) {
            ForEach(ex, id: \.self) { x in
                Button { Speech.shared.say(x[0]) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        marked(x[0], underline: true).font(.system(size: 18))
                        Text(x[1]).font(.system(size: 14)).foregroundStyle(Color.sub)
                    }
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true).padding(.vertical, 11).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(Touch(feel: .sound)).accessibilityHint("例文を読み上げる")
                .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 2) }
            }
            HStack { Text("近い意味").font(.system(size: 16, weight: .heavy)).accessibilityAddTraits(.isHeader); Spacer() }.padding(.top, 14).padding(.bottom, 11)
                .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 2) }
        }
    }
    private var tiles: some View {
        LazyVGrid(columns: coreColumns, spacing: 14) {
            ForEach(Array(core.items.enumerated()), id: \.offset) { _, i in
                if let p = i.p, let w = i.w {
                    Button { item = i } label: { CoreTile(title: phrase(w, core), under: i.ja ?? "") { CoreArt(p: p, side: $0) } }.buttonStyle(Touch()).accessibilityIdentifier("item-\(w)")
                } else if let w = i.id.flatMap({ Library.shared.word($0) }) {
                    Button { word = w } label: { CoreTile(title: phrase(w.w, core), under: w.ja, done: study.isOK(w.id)) { PictureView(word: w, side: $0) } }.buttonStyle(Touch()).accessibilityIdentifier("item-\(w.w)")
                }
            }
        }
        .textRenderer(Marker(color: .marker))
    }
    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(Array(core.items.enumerated()), id: \.offset) { _, i in
                if let p = i.p, let w = i.w {
                    Button { item = i } label: {
                        HStack(spacing: 16) {
                            CoreArt(p: p, side: 80).padding(6).card(14, width: 2.5, on: .art)
                            VStack(alignment: .leading, spacing: 2) {
                                phrase(w, core).font(.system(size: 23, weight: .heavy)).textRenderer(Marker(color: .marker))
                                if let r = i.rest, let m = i.mean { Text(core.w.hasPrefix("-") ? "\(r) \(m) ＋ \(core.w)" : "\(core.w) ＋ \(r) \(m)").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sub) }
                                Text(i.ja ?? "").font(.system(size: 16, weight: .heavy))
                            }
                            .lineLimit(1).minimumScaleFactor(0.7)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 9).contentShape(Rectangle()).accessibilityElement(children: .combine)
                    }
                    .buttonStyle(Touch()).accessibilityIdentifier("item-\(w)")
                    .overlay(alignment: .top) { Rectangle().fill(Color.line).frame(height: 2) }
                }
            }
        }
    }
}

/// A phrase with its drawing and example sentence.
struct CoreItemSheet: View {
    let item: Core.Item, core: Core
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("close") }
            VStack(alignment: .leading, spacing: 0) {
                GeometryReader { g in
                    let z = min(290, g.size.width, g.size.height)
                    CoreArt(p: item.p ?? core.p, side: z - 40).padding(20).card(18, on: .art).frame(width: g.size.width, height: g.size.height)
                }
                .frame(minHeight: 150, maxHeight: 300).padding(.vertical, 12).accessibilityHidden(true)
                HStack(spacing: 2) {
                    phrase(item.w ?? "", core).font(.system(size: 34, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.6).textRenderer(Marker(color: .marker))
                    Spacer(minLength: 4)
                    IconButton(name: "speaker.wave.2.fill", label: "音声", size: 24, feel: .sound) { Speech.shared.say(item.w ?? "") }.padding(.trailing, -8)
                }
                if let r = item.rest, let m = item.mean { Text(core.w.hasPrefix("-") ? "\(r) \(m) ＋ \(core.w) \(core.ja)" : "\(core.w) \(core.ja) ＋ \(r) \(m)").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub).padding(.top, 4) }
                Text(item.ja ?? "").font(.system(size: 22, weight: .heavy)).minimumScaleFactor(0.7).padding(.top, 8).padding(.bottom, 10)
                Rectangle().fill(Color.line).frame(height: 2)
                Button { Speech.shared.say(item.en ?? "") } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        marked(item.en ?? "", underline: true).font(.system(size: 18))
                        Text(item.tr ?? "").font(.system(size: 15)).foregroundStyle(Color.sub)
                    }
                    .multilineTextAlignment(.leading).padding(.top, 10).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(Touch(feel: .sound)).accessibilityHint("例文を読み上げる")
                Spacer(minLength: 16)
            }
            .padding(.horizontal, 20)
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }
}

/// A sentence with a gap and three drawings.
struct CoreQuizView: View {
    @State var quiz: CoreQuiz
    @State private var ready = false  // a finger that is still on the screen after the answer must not turn the page
    @Environment(\.dismiss) private var dismiss
    @Environment(Study.self) private var study

    var body: some View {
        VStack(spacing: 0) {
            if quiz.now == nil { finished } else {
                HStack(spacing: 10) {
                    IconButton(name: "xmark", label: "閉じる") { dismiss() }.accessibilityIdentifier("core-close")
                    Bar(value: Double(quiz.done) / Double(quiz.total), tint: Color.sun)
                    Text("\(min(quiz.done + 1, quiz.total)) / \(quiz.total)").font(.system(size: 16, weight: .bold)).monospacedDigit()
                }
                .padding(.leading, 10).padding(.trailing, 20).frame(height: 52)
                if let q = quiz.now { question(q).id(q.id) }
            }
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .onDisappear { Speech.shared.stop() }
    }

    /// The gap is a line; in the answer it holds the word.
    private func sentence(_ q: CoreQuiz.Question, filled: Bool) -> Text {
        let p = q.en.split(separator: "＿", maxSplits: 1, omittingEmptySubsequences: false).map(String.init), key = q.core.w.replacingOccurrences(of: "-", with: "")
        let first = p[0].isEmpty || p[0].hasSuffix(". ")
        // Underscores, not underlined spaces: at the start or the end of a line the spaces were left out, and the line with them.
        let gap = filled ? Text(verbatim: first ? key.prefix(1).uppercased() + key.dropFirst() : key).underline() : Text(verbatim: "_____")
        return Text(verbatim: p[0]) + gap + Text(verbatim: p.count > 1 ? p[1] : "")
    }
    private func words(_ q: CoreQuiz.Question, filled: Bool) -> some View {
        VStack(spacing: 10) {
            sentence(q, filled: filled).font(.system(size: 24, weight: .heavy)).lineLimit(3).minimumScaleFactor(0.7)
                .accessibilityLabel(q.en.replacingOccurrences(of: "＿", with: filled ? q.core.w : "、空欄、")).accessibilityIdentifier("ask-\(q.core.w)")
            Text(q.tr).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub).lineLimit(3).minimumScaleFactor(0.8)
        }
        .multilineTextAlignment(.center).padding(.horizontal, 20)
    }

    private var answered: Bool { quiz.picked != nil }
    /// After the answer the drawings stay where they are; only as much smaller as the button needs.
    private func question(_ q: CoreQuiz.Question) -> some View {
        VStack(spacing: 0) {
            words(q, filled: answered).padding(.top, 16).padding(.bottom, 18).layoutPriority(1)
            GeometryReader { g in
                let h = g.size.height, wide = g.size.width > h * 1.3
                let z = wide ? min(210, (g.size.width - 28) / 3, h) : min(200, (h - 28) / 3)
                let all = wide ? z : 3 * z + 28, room = h - 64, k = answered ? min(1, room / all) : 1, mid = answered ? min(h / 2, room - all * k / 2) : h / 2
                let l = wide ? AnyLayout(HStackLayout(spacing: 14)) : AnyLayout(VStackLayout(spacing: 14))
                l { ForEach(q.choices) { tile($0, q, z) } }.scaleEffect(k).position(x: g.size.width / 2, y: mid)
            }
            .overlay(alignment: .bottom) { if answered { Button("次へ") { quiz.next() }.buttonStyle(BigButton()).offset(y: 8).accessibilityIdentifier("core-next").transition(.opacity) } }
            .padding(.horizontal, 20).padding(.bottom, 20)
        }
        .contentShape(Rectangle()).onTapGesture { if answered, ready { Haptic.main.play(); quiz.next() } }
        .allowsHitTesting(!answered || ready)
    }
    private func tile(_ c: Core, _ q: CoreQuiz.Question, _ z: CGFloat) -> some View {
        let right = answered && c == q.core, miss = !right && c == quiz.picked
        return Button { pick(c, q) } label: {
            VStack(spacing: z * 0.02) {
                CoreArt(p: c.p, side: z * 0.66)
                Text(verbatim: c.w).font(.system(size: max(15, z * 0.11), weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                if answered { Text(c.ja).font(.system(size: max(13, z * 0.085), weight: right ? .heavy : .medium)).foregroundStyle(right ? Color.ink : Color.sub).lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 17) }
            }
            .modifier(OnArt()).frame(width: z, height: z).background(Color.art, in: RoundedRectangle(cornerRadius: 24))
            .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.ink, lineWidth: 3) }
            .overlay(alignment: .top) {
                Group {
                    if right { Circle().stroke(Color.right.opacity(0.62), lineWidth: z * 0.07) } else if miss { Cross().stroke(Color.wrong.opacity(0.66), style: StrokeStyle(lineWidth: z * 0.07, lineCap: .round)).padding(z * 0.04) }
                }
                .frame(width: z * 0.56, height: z * 0.56).padding(.top, z * 0.1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: nil)).allowsHitTesting(!answered)
        .accessibilityLabel((right ? "正解、" : miss ? "不正解、" : "") + "\(c.w)、\(c.ja)").accessibilityIdentifier("pick-\(c.w)")
    }
    private func pick(_ c: Core, _ q: CoreQuiz.Question) {
        guard !answered else { return }
        let right = c == q.core
        Ding.play(right)
        withAnimation(.snappy(duration: 0.25)) { quiz.pick(c) }
        if right, study.s.sound, !q.core.isPart { Task { try? await Task.sleep(for: .seconds(Ding.length)); if quiz.now?.id == q.id { Speech.shared.say(q.core.w) } } }  // after the sound, unless the user is already further
        let said: String = right ? "正解" : "不正解"
        AccessibilityNotification.Announcement(said).post()
        ready = false; Task { try? await Task.sleep(for: .seconds(0.4)); ready = true }
    }
    private var finished: some View {
        VStack(spacing: 0) {
            Spacer()
            Text("\(quiz.right) / \(quiz.total) 正解").font(.system(size: 34, weight: .heavy)).monospacedDigit().accessibilityIdentifier("core-score")
            Spacer()
            VStack(spacing: 12) {
                if let g = quiz.group {
                    Button("もう\(CoreQuiz.length)問") { quiz = CoreQuiz(group: g, study: study) }.buttonStyle(BigButton()).accessibilityIdentifier("core-more")
                    Button("閉じる") { dismiss() }.buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("core-end")
                } else { Button("閉じる") { dismiss() }.buttonStyle(BigButton()).accessibilityIdentifier("core-end") }
            }
            .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity).onAppear { Haptic.done.play() }
    }
}
