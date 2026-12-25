import SwiftUI

extension Color {
    static let ink = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
    static let line = Color(white: 0.87), track = Color(white: 0.9), sub = Color(white: 0.33)
}

extension View {
    /// The black frame used for every card.
    func card(_ r: CGFloat = 16, width: CGFloat = 3) -> some View {
        background(Color.white, in: RoundedRectangle(cornerRadius: r))
            .overlay { RoundedRectangle(cornerRadius: r).strokeBorder(Color.ink, lineWidth: width) }
    }
}

struct BigButton: ButtonStyle {
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 20, weight: .heavy)).foregroundStyle(.white)
            .frame(maxWidth: .infinity).frame(height: 58)
            .background(on ? Color.ink : Color(white: 0.7), in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Pill: ButtonStyle {
    var filled = false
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
        return t + (p.offset % 2 == 1 ? (underline ? x.bold().underline() : x.bold()) : x)
    }
}

struct Pron: View {
    let word: Word
    var body: some View {
        HStack(spacing: 14) {
            Text(verbatim: "/\(word.ip)/")
            marked(word.kn, underline: false)
        }
        .font(.system(size: 16)).lineLimit(1).minimumScaleFactor(0.6)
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
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: size, weight: .bold)).foregroundStyle(Color.ink)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }
}
