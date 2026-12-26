import SwiftUI

extension Color {
    /// One gray by day, another one in the dark.
    private static func gray(_ day: Double, _ night: Double) -> Color { Color(UIColor { UIColor(white: $0.userInterfaceStyle == .dark ? night : day, alpha: 1) }) }
    /// Text and frames, and what they stand on. "night" is the black that stays black, on the accent color and on the books.
    static let ink = gray(17 / 255, 0.95), paper = gray(1, 0.07), night = Color(white: 17 / 255)
    /// The page about Plus: cards on gray.
    static let desk = gray(0.955, 0.07), sheet = gray(1, 0.14)
    /// The accent color: yellow, or the one chosen with Plus. "onSun" is the text on it, "sunPaper" what lies behind a drawing.
    static var sun: Color { Theme.shared.tone.color }
    static var onSun: Color { Theme.shared.tone.text }
    /// The accent color where nothing black stands on it: a dark one gets lighter in the dark.
    static var glow: Color { let day = UIColor(sun), night = UIColor(sunPaper); return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day }) }
    static var sunPaper: Color { Theme.shared.tone.ground }
    /// Behind words. In the dark the words are white, so it lets the page through.
    static var marker: Color { let t = Theme.shared.tone, day = UIColor(t.ground), night = UIColor(t.ground).withAlphaComponent(0.38); return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day }) }
    /// The levels of an exam from easy to hard: green, blue, purple, pink, red. They do not follow the accent color.
    static func level(_ b: Book) -> Color {
        let c: [(Double, Double, Double)] = [(111, 220, 140), (134, 182, 255), (198, 166, 255), (255, 156, 203), (255, 130, 114)]
        let v = c[min(Library.shared.level(b), c.count - 1)]
        return Color(red: v.0 / 255, green: v.1 / 255, blue: v.2 / 255)
    }
    /// The circle on the right answer and the cross on a wrong one.
    static let right = Color(red: 230 / 255, green: 26 / 255, blue: 38 / 255), wrong = Color(red: 22 / 255, green: 104 / 255, blue: 232 / 255)
    static let line = gray(0.87, 0.26), track = gray(0.9, 0.24), sub = gray(0.33, 0.72), hint = gray(0.45, 0.6), pale = gray(0.82, 0.36), off = gray(0.7, 0.3), far = gray(0.72, 0.4), knob = gray(17 / 255, 0.55)
    /// Behind a drawing.
    static let art = Color(UIColor { $0.userInterfaceStyle == .dark ? Art.dimmed.ground : .white })
}

struct Cross: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.move(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }
    }
}

extension View {
    /// Takes its place either way.
    func shown(_ on: Bool, id: String) -> some View {
        ZStack {
            hidden().accessibilityHidden(true)
            if on { accessibilityIdentifier(id).transition(.opacity) }
        }
    }
    /// The black frame used for every card.
    func card(_ r: CGFloat = 16, width: CGFloat = 3, on ground: Color = .paper) -> some View {
        background(ground, in: RoundedRectangle(cornerRadius: r))
            .overlay { RoundedRectangle(cornerRadius: r).strokeBorder(Color.ink, lineWidth: width) }
    }
}

struct BigButton: PrimitiveButtonStyle {
    var fill: Color?  // nil: the accent color
    var tone = Theme.shared.tone
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) { Haptic.main.play(); configuration.trigger() } label: { configuration.label }.buttonStyle(BigLook(fill: fill ?? tone.color, text: fill == nil ? tone.text : .ink))
    }
}
private struct BigLook: ButtonStyle {
    let fill: Color, text: Color
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 20, weight: .heavy)).foregroundStyle(on ? text : .white)
            .frame(maxWidth: .infinity).frame(height: 58)
            .background(on ? fill : Color.off, in: RoundedRectangle(cornerRadius: 16))
            .overlay { if on { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) } }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Pill: PrimitiveButtonStyle {
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) { Haptic.tap.play(); configuration.trigger() } label: { configuration.label }.buttonStyle(PillLook(filled: filled))
    }
}
private struct PillLook: ButtonStyle {
    let filled: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 14, weight: .bold)).foregroundStyle(filled ? Color.paper : .ink)
            .padding(.horizontal, 13).padding(.vertical, 6)
            .background(filled ? Color.ink : .paper, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2) }
            .contentShape(Capsule())
    }
}

struct Bar: View {
    var value: Double
    var tint: Color?  // with a black frame
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.track)
                if value > 0 { Capsule().fill(tint ?? Color.ink).overlay { if tint != nil { Capsule().strokeBorder(Color.ink, lineWidth: 2) } }.frame(width: max(g.size.height, g.size.width * min(1, value))) }
            }
        }
        .frame(height: tint == nil ? 10 : 12).accessibilityHidden(true)
    }
}

struct BookCover: View {
    let book: Book
    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4, bottomTrailingRadius: 9, topTrailingRadius: 9)
        Text(book.cover).font(.system(size: 17, weight: .heavy)).foregroundStyle(Color.ink).lineLimit(2).minimumScaleFactor(0.5)
            .multilineTextAlignment(.center).padding(.leading, 12).padding(.trailing, 5)
            .frame(width: 50, height: 60).background(Color.level(book))
            .overlay(alignment: .leading) { Rectangle().fill(Color.ink).frame(width: 2).padding(.leading, 8) }
            .clipShape(shape).environment(\.colorScheme, .light).overlay { shape.strokeBorder(Color.ink, lineWidth: 3) }
            .accessibilityHidden(true)
    }
}

/// Text in the data marks the important part with * *.
func marked(_ s: String, underline: Bool) -> Text {
    s.split(separator: "*", omittingEmptySubsequences: false).enumerated().reduce(Text(verbatim: "")) { t, p in
        let x = Text(verbatim: String(p.element))
        return t + (p.offset % 2 == 1 ? (underline ? x.bold().underline() : x.fontWeight(.heavy)) : x)
    }
}

/// The word itself, as large as it can be; a long idiom takes two lines.
struct WordTitle: View {
    let word: Word, size: CGFloat
    var body: some View {
        let long = word.w.count > 22
        Text(verbatim: word.w).font(.system(size: long ? 27 : size, weight: .heavy)).lineLimit(long ? 2 : 1).minimumScaleFactor(0.45)
    }
}

struct Pron: View {
    let word: Word
    var side: HorizontalAlignment = .leading
    /// On one line when it fits, otherwise one under the other.
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { both }.lineLimit(1).fixedSize()
            VStack(alignment: side, spacing: 2) { both }.multilineTextAlignment(side == .center ? .center : .leading)
        }
        .font(.system(size: 16))
    }
    @ViewBuilder private var both: some View {
        Text(verbatim: word.ip)
        marked(whole, underline: false)
    }
    /// An idiom goes to the next line between its words, never inside one (U+2060 holds the letters together).
    private var whole: String {
        word.kn.split(separator: " ").map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: " ")
    }
}

struct PageHead<L: View, R: View>: View {
    let title: String
    @ViewBuilder var left: L
    @ViewBuilder var right: R
    var body: some View {
        ZStack {
            Text(title).font(.system(size: 18, weight: .bold)).accessibilityAddTraits(.isHeader)
            HStack { left; Spacer(); right }
        }
        .padding(.horizontal, 20).frame(height: 52)
    }
}

struct IconButton: View {
    let name: String, label: String
    var size: CGFloat = 22
    var feel: Haptic?  // nil: "back" for close and back, "tap" for the rest
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                if name.hasSuffix(".fill") { Image(systemName: name).foregroundStyle(Color.sun); Image(systemName: String(name.dropLast(5))) } else { Image(systemName: name) }
            }
            .font(.system(size: size, weight: .bold)).foregroundStyle(Color.ink)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: feel ?? (label == "閉じる" || label == "戻る" ? .back : .tap))).accessibilityLabel(label)
    }
}

/// Letters that stay in one line.
func held(_ s: String) -> String { s.map(String.init).joined(separator: "\u{2060}") }
/// Japanese in a narrow place: a second line starts at the next phrase, never inside a word (U+2060 holds the letters together).
func phrased(_ s: String) -> String {
    let c = Array(s)
    var o = "", inside = false
    for i in c.indices {
        o.append(c[i])
        if c[i] == "（" { inside = true } else if c[i] == "）" { inside = false }
        guard i + 1 < c.count else { break }
        let head = String(c[...i]), rest = c.count - i - 1
        let end = "）、をに".contains(c[i]) || head.hasSuffix("から") || head.hasSuffix("ければ")
        if inside || i < 2 || rest < 2 || !end || "）、も".contains(c[i + 1]) { o.append("\u{2060}") }
    }
    return o
}
