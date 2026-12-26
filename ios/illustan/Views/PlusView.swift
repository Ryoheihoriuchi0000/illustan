import SwiftUI
import StoreKit

/// What Plus does, then the yearly price beside the free plan, then every plan.
struct PlusView: View {
    @Environment(Study.self) private var study
    @Environment(PlusStore.self) private var store
    @Environment(Ads.self) private var ads
    @Environment(\.dismiss) private var dismiss
    @State private var step = 1
    @State private var pick = PlusStore.yearly
    @State private var note: String?
    @State private var room: CGFloat = 0  // between the title and the price
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            // The title stays: scrolled up, the page would lie under the clock.
            PageHead(title: "Plusプラン") {
                IconButton(name: "chevron.left", label: "戻る") { if step > 1 { step -= 1 } else { dismiss() } }.padding(.leading, -14).accessibilityIdentifier("plus-back")
            } right: { EmptyView() }
            .frame(maxWidth: 560).frame(maxWidth: .infinity).environment(\.colorScheme, .light).background(Color.sun.ignoresSafeArea(edges: scheme == .dark ? [] : .top))  // in the dark the clock is white
            ScrollView {
                VStack(spacing: 0) {
                    if step == 2 { Color.clear.frame(height: 4) } else { headline.foregroundStyle(Color.onSun).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).frame(minHeight: 34).padding(.horizontal, 20).padding(.bottom, 12) }
                    Group { switch step { case 1: what; case 2: compare; default: plans } }.padding(.horizontal, 20)
                }
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40).fill(Color.sun).frame(height: 1000 + 88).offset(y: -1000)
                }
                .padding(.bottom, step == 2 ? 10 : 16)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
            .id(step).scrollBounceBehavior(.basedOnSize)
            bottom.padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 12).frame(maxWidth: 560)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.desk).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .overlay { if store.busy { ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper.opacity(0.6)) } }
        .task { await store.load() }
        .alert(note ?? "", isPresented: Binding(get: { note != nil }, set: { if !$0 { note = nil } })) { Button("OK") { Haptic.tap.play() } }
        .onChange(of: note) { _, n in if n != nil { Haptic.warn.play() } }
    }

    // MARK: 1
    private var left: Int { study.book.words.count - study.learned(in: study.book) }
    private func days(_ n: Int) -> Int { (left + n - 1) / n }
    private var headline: Text {
        if step == 3 { return Text("App Store でいつでも解約できます").font(.system(size: 17, weight: .bold)) }
        if left < 30 { return Text("Plusで、1日の単語数の上限なし").font(.system(size: 17, weight: .bold)) }
        // When it does not fit in one line, the second one starts at the name of the book, never inside it.
        let n = "\(days(20))日", book = "（\(study.book.title)）"
        let line = Text(held("1日20語なら") + "\u{2060}").font(.system(size: 17, weight: .bold)) + Text(held(n) + "\u{2060}").font(.system(size: 24, weight: .heavy)) + Text(held("で完了") + held(book)).font(.system(size: 17, weight: .bold))
        return line.accessibilityLabel(Text("1日20語なら\(n)で完了\(book)"))
    }
    private var what: some View {
        VStack(alignment: .leading, spacing: 18) {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Image(systemName: "infinity").font(.system(size: 26, weight: .bold)).frame(width: 40)
                Text("1日の単語数の上限なし").font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            if left >= 30 {
                ForEach([10, 20, 30], id: \.self) { n in
                    HStack(spacing: 12) {
                        Text("\(n)語").font(.system(size: 15, weight: .bold)).frame(width: 44, alignment: .leading)
                        GeometryReader { g in
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 6).fill(n > 10 ? Color.sun : Color.pale).overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.ink, lineWidth: n > 10 ? 3 : 0) }.frame(width: max(8, (g.size.width - 76) * CGFloat(days(n)) / CGFloat(days(10))))
                                Text("\(days(n))日").font(.system(size: n > 10 ? 22 : 16, weight: n > 10 ? .heavy : .bold)).fixedSize()
                            }
                            .frame(height: g.size.height)
                        }
                        .frame(height: 26)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Rectangle().fill(Color.line).frame(height: 2)
        colors
        Rectangle().fill(Color.line).frame(height: 2)
        accents
        if ads.on {
            Rectangle().fill(Color.line).frame(height: 2)
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: "rectangle.slash").font(.system(size: 24, weight: .bold)).frame(width: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("広告なし").font(.system(size: 18, weight: .bold))
                    Text("バナー広告と起動広告を非表示").font(.system(size: 15)).foregroundStyle(Color.sub)
                }
            }
        }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sheet, in: RoundedRectangle(cornerRadius: 18))
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                Image(systemName: "paintpalette").font(.system(size: 26, weight: .bold)).frame(width: 40)
                Text("カラーの絵").font(.system(size: 18, weight: .bold))
            }
            ForEach([false, true], id: \.self) { c in
                HStack(spacing: 8) {
                    ForEach(["red", "staple", "exotic", "venture", "stroke"].compactMap { Library.shared.word($0) }) { w in
                        GeometryReader { g in PictureView(word: w, side: g.size.width, color: c) }
                            .aspectRatio(1, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.ink, lineWidth: 2) }
                    }
                }
                .accessibilityElement().accessibilityLabel(c ? "カラーの絵" : "白黒の絵")
            }
            (Text("思い出せた画像の数が").font(.system(size: 15, weight: .bold)) + Text("1.4倍").font(.system(size: 22, weight: .heavy))).padding(.top, 4)
            ForEach([(name: "白黒", n: 6.15), (name: "カラー", n: 8.71)], id: \.name) { r in
                HStack(spacing: 12) {
                    Text(r.name).font(.system(size: 15, weight: .bold)).frame(width: 52, alignment: .leading)
                    GeometryReader { g in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 6).fill(r.n > 7 ? Color.sun : Color.pale).overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color.ink, lineWidth: r.n > 7 ? 3 : 0) }.frame(width: max(8, (g.size.width - 88) * r.n / 8.71))
                            Text("\(r.n, format: .number.precision(.fractionLength(2)))枚").font(.system(size: r.n > 7 ? 19 : 15, weight: r.n > 7 ? .heavy : .bold)).fixedSize()
                        }
                        .frame(height: g.size.height)
                    }
                    .frame(height: 22)
                }
                .accessibilityElement(children: .combine)
            }
            Text("大学生34人が、カラーと白黒の画像を15枚ずつ見た後に思い出せた平均。出典：Duman, Aytulum (2026), Faculty of Letters Journal of Social Sciences 50(2)")
                .font(.system(size: 11)).foregroundStyle(Color.sub).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accents: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Image(systemName: "paintbrush.pointed").font(.system(size: 24, weight: .bold)).frame(width: 40)
                Text("アクセントカラーの変更").font(.system(size: 18, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            HStack(spacing: 0) {
                ForEach(Array(Tone.presets.enumerated()), id: \.offset) { i, p in
                    if i > 0 { Spacer(minLength: 2) }
                    Circle().fill(Tone(p.hex).color).overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }.frame(maxWidth: 24).aspectRatio(1, contentMode: .fit)
                }
                Spacer(minLength: 2)
                Wheel().overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }.frame(maxWidth: 24).aspectRatio(1, contentMode: .fit)
            }
            HStack(spacing: 12) { ForEach([0, 1, 2], id: \.self) { ToneSample(tone: Tone(Tone.presets[$0].hex), words: ["old", "help"], height: 34) } }
        }
        .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .ignore).accessibilityLabel("アクセントカラーの変更")
    }

    // MARK: 2
    /// The lines of the table (two more while there are advertisements) share the height that is left, so all of them are seen at once on the smallest iPhone too.
    private var row: CGFloat { min(46, max(34, ((room - 14) / (ads.on ? 7 : 5)).rounded(.down))) }
    private var compare: some View {
        VStack(spacing: 0) {
            line(top: true) { Text("") } _: { tag("無料", Color(white: 0.4), .white) } _: { tag("Plus", Color.sun, Color.onSun) }
            line { Text("1日の単語数") } _: { Text("10語まで").foregroundStyle(Color.sub) } _: { cell("上限なし") { Image(systemName: "infinity").font(.system(size: 19, weight: .heavy)) } }
            line { Text("絵") } _: { cell("白黒", false) { drawing(false) } } _: { cell("カラー") { drawing(true) } }
            line { Text("アクセントカラー") } _: { cell("黄色", false) { dot(Tone.presets[0].hex) } } _: { cell("選べる") { HStack(spacing: -7) { ForEach([4, 1, 2], id: \.self) { dot(Tone.presets[$0].hex) } } } }
            if ads.on {
                line { Text("バナー広告") } _: { cell("あり", false) { phone(0.26) } } _: { cell("なし") { phone(0) } }
                line { Text("起動広告") } _: { cell("あり", false) { phone(1) } } _: { cell("なし") { phone(0) } }
            }
            line { Text("復習と記録") } _: { ring(Color.sub) } _: { ring(Color.ink) }
        }
        .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        .background(alignment: .trailing) { Color.sun.opacity(0.2).frame(width: 114) }
        .background(Color.sheet).clipShape(RoundedRectangle(cornerRadius: 18))
    }
    private func line<A: View, B: View, C: View>(top: Bool = false, @ViewBuilder _ a: () -> A, @ViewBuilder _ b: () -> B, @ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 0) {
            a().frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16)
            b().frame(width: 100)
            c().frame(width: 114)
        }
        .frame(height: row).accessibilityElement(children: .combine)
        .overlay(alignment: .top) { if !top { Rectangle().fill(Color.line).frame(height: 2) } }
    }
    private func tag(_ t: String, _ back: Color, _ front: Color) -> some View {
        Text(t).font(.system(size: 16, weight: .heavy)).foregroundStyle(front).frame(width: 76, height: 32).background(back, in: Capsule())
    }
    /// A small picture and its word.
    private func cell<P: View>(_ t: String, _ plus: Bool = true, @ViewBuilder _ picture: () -> P) -> some View {
        HStack(spacing: 5) { picture().accessibilityHidden(true); Text(t).fontWeight(plus ? .heavy : .bold).foregroundStyle(plus ? Color.ink : Color.sub).fixedSize() }
    }
    @ViewBuilder private func drawing(_ color: Bool) -> some View {
        let z = min(34, row - 7)
        if let w = Library.shared.word("exotic") {
            PictureView(word: w, side: z, color: color).clipShape(RoundedRectangle(cornerRadius: 7)).overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.ink, lineWidth: 1.5) }
        }
    }
    private func dot(_ hex: String) -> some View { Circle().fill(Tone(hex).color).overlay { Circle().strokeBorder(Color.ink, lineWidth: 1.5) }.frame(width: 18, height: 18) }
    /// A phone; the gray part of its screen is the advertisement.
    private func phone(_ ad: CGFloat) -> some View {
        let h = min(30, row - 8)
        return RoundedRectangle(cornerRadius: 4).fill(Color.paper)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.hint).frame(height: h * ad) }
            .clipShape(RoundedRectangle(cornerRadius: 4)).overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Color.ink, lineWidth: 2) }.frame(width: h * 0.56, height: h)
    }
    private func ring(_ c: Color) -> some View { Circle().strokeBorder(c, lineWidth: 3).frame(width: 19, height: 19).accessibilityLabel("あり") }

    // MARK: 3
    private var plans: some View {
        VStack(spacing: 14) {
            plan(PlusStore.yearly) {
                VStack(alignment: .leading, spacing: 4) { Text("年額プラン").font(.system(size: 19, weight: .heavy)); Text("12か月 \(price(PlusStore.yearly))").font(.system(size: 17, weight: .bold)) }
                Spacer()
                if let m = perMonth { Text("\(m)/月").font(.system(size: 17, weight: .bold)) }
            }
            plan(PlusStore.monthly) {
                Text("月額プラン").font(.system(size: 19, weight: .heavy)); Spacer(); Text("\(price(PlusStore.monthly))/月").font(.system(size: 17, weight: .bold))
            }
            plan(PlusStore.lifetime) {
                Text("買い切り").font(.system(size: 19, weight: .heavy)); Text("支払いは1回だけ").font(.system(size: 13)).foregroundStyle(Color.sub); Spacer(); Text(price(PlusStore.lifetime)).font(.system(size: 17, weight: .bold))
            }
        }
    }
    private func plan<V: View>(_ id: String, @ViewBuilder _ v: () -> V) -> some View {
        let on = pick == id, best = id == PlusStore.yearly
        return Button { pick = id } label: {
            HStack(spacing: 10) { v() }.lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 22).padding(.top, best ? 34 : 24).padding(.bottom, best ? 18 : 24)
                .background(Color.sheet)
                .overlay(alignment: .topLeading) {
                    if best {
                        Text("お買い得").font(.system(size: 14, weight: .heavy)).foregroundStyle(Color.onSun).padding(.horizontal, 14).frame(height: 30)
                            .background(Color.sun, in: UnevenRoundedRectangle(bottomTrailingRadius: 12))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Color.ink : Color.pale, lineWidth: on ? 3 : 2) }
                .contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier(id).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func price(_ id: String) -> String { store.products[id]?.displayPrice ?? "—" }
    private var perMonth: String? { sum(PlusStore.yearly) { $0 / 12 } }
    private var whole: String? { sum(PlusStore.monthly) { $0 * 12 } }
    private func sum(_ id: String, _ f: (Decimal) -> Decimal) -> String? {
        guard let p = store.products[id], let a = store.amount(id) else { return nil }
        return p.priceFormatStyle.format(f(a))
    }

    // MARK: bottom
    private var ready: Bool { store.products[step == 3 ? pick : PlusStore.yearly] != nil }
    private var bottom: some View {
        VStack(spacing: 12) {
            if step == 1 {
                Text("App Store でいつでも解約できます").font(.system(size: 14)).foregroundStyle(Color.sub)
                Button("プランを選択する") { step = 2 }.buttonStyle(BigButton()).accessibilityIdentifier("plus-next")
            } else {
                if step == 2, ready {
                    VStack(spacing: 4) {
                        if let whole { (Text("月額プランの12か月分 ") + Text(whole).strikethrough().bold()).font(.system(size: 15)).foregroundStyle(Color.sub) }
                        (Text("12か月 ").font(.system(size: 18, weight: .bold)) + Text(price(PlusStore.yearly)).font(.system(size: 32, weight: .heavy)))
                        if let perMonth { Text("1か月あたり\(perMonth)").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.sub) }
                        Text("App Store でいつでも解約できます").font(.system(size: 14)).padding(.top, 6)
                    }
                }
                if !ready {
                    if store.loading { ProgressView().frame(height: 44) } else {
                        Text("価格を読み込めませんでした。").font(.system(size: 14))
                        Button("再読み込み") { Task { await store.load() } }.buttonStyle(Pill())
                    }
                }
                if step == 3 { links }
                Button(step == 3 && pick == PlusStore.lifetime ? "購入する" : "購読する") { buy(step == 3 ? pick : PlusStore.yearly) }
                    .buttonStyle(BigButton()).disabled(!ready || store.busy).accessibilityIdentifier("plus-buy")
                if step == 2 {
                    Button("全てのプランを見る") { step = 3 }.buttonStyle(BigButton(fill: .paper)).accessibilityIdentifier("plus-all")
                    links
                } else {
                    Text(verbatim: phrased(Self.terms[0]) + "\n" + phrased(Self.terms[1])).accessibilityLabel(Self.terms.joined())
                        .font(.system(size: 12)).foregroundStyle(Color.sub).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        .opacity(pick == PlusStore.lifetime ? 0 : 1).accessibilityHidden(pick == PlusStore.lifetime)
                }
            }
        }
    }
    private static let terms = ["購読は、期間が終わる24時間前までに解約しない限り、同じ期間・同じ価格で自動的に更新されます。", "解約は App Store からいつでもできます。"]
    private var links: some View {
        HStack {
            Button("購入を復元") { restore() }.accessibilityIdentifier("plus-restore")
            Spacer()
            Link("利用規約", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            Spacer()
            Link("プライバシーポリシー", destination: URL(string: "https://ryoheihoriuchi0000.github.io/roze-privacy.html")!)
        }
        .buttonStyle(Touch()).font(.system(size: 13)).underline().foregroundStyle(Color.sub).frame(minHeight: 32).padding(.horizontal, 12)
    }
    private func buy(_ id: String) {
        Task {
            switch await store.buy(id) {
            case .done: Haptic.done.play(); dismiss()
            case .cancelled: Haptic.back.play()
            case .waiting: note = "承認を待っています。承認されるとPlusになります。"
            case .failed: note = "購入できませんでした。もう一度お試しください。"
            }
        }
    }
    private func restore() {
        Task {
            guard let on = await store.restore() else { return }
            if on { Haptic.done.play(); dismiss() } else { note = "購入の記録が見つかりませんでした。" }
        }
    }
}
