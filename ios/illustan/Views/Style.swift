import SwiftUI

extension Color {
    static let ink = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
    /// The accent color: yellow, or the one chosen with Plus. "onSun" is the text on it, "sunPaper" what lies behind a drawing.
    static var sun: Color { Theme.shared.tone.color }
    static var onSun: Color { Theme.shared.tone.text }
    static var sunPaper: Color { Theme.shared.tone.ground }
    static let line = Color(white: 0.87), track = Color(white: 0.9), sub = Color(white: 0.33)
}

extension View {
    /// The black frame used for every card.
    func card(_ r: CGFloat = 16, width: CGFloat = 3) -> some View {
        background(Color.white, in: RoundedRectangle(cornerRadius: r))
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
            .background(on ? fill : Color(white: 0.7), in: RoundedRectangle(cornerRadius: 16))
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
        configuration.label.font(.system(size: 14, weight: .bold)).foregroundStyle(filled ? .white : Color.ink)
            .padding(.horizontal, 13).padding(.vertical, 6)
            .background(filled ? Color.ink : .white, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.ink, lineWidth: 2) }
            .contentShape(Capsule())
    }
}

struct Bar: View {
    var value: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.track)
                if value > 0 { Capsule().fill(Color.ink).frame(width: max(g.size.height, g.size.width * min(1, value))) }
            }
        }
        .frame(height: 10).accessibilityHidden(true)
    }
}

struct BookCover: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 17, weight: .heavy)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.5)
            .multilineTextAlignment(.center).padding(.leading, 11).padding(.trailing, 4)
            .frame(width: 50, height: 60).background(Color.ink)
            .overlay(alignment: .leading) { Rectangle().fill(.white).frame(width: 2).padding(.leading, 6) }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4, bottomTrailingRadius: 9, topTrailingRadius: 9))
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
            Image(systemName: name).font(.system(size: size, weight: .bold)).foregroundStyle(Color.ink)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(Touch(feel: feel ?? (label == "閉じる" || label == "戻る" ? .back : .tap))).accessibilityLabel(label)
    }
}
