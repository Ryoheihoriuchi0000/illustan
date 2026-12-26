import SwiftUI

/// Shown once, before the first study: an ordinary illustration (ios/tools/scene.svg) and the drawing of the app for the same word.
struct IntroView: View {
    let go: () -> Void

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 420) - 48
            let side = max(110, min(206, w - 146, (g.size.height - 324) / 2))  // 324: everything but the two pictures
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Text("\(AppInfo.name)の絵はピクト").font(.system(size: 28, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(height: 36).padding(.bottom, 24).accessibilityAddTraits(.isHeader)
                HStack(spacing: 14) {
                    Image("scene").resizable().interpolation(.high).frame(width: side, height: side).modifier(Frame())
                        .accessibilityLabel("夕方の街のバス停に、かばんを持った人と猫がいるイラスト")
                    VStack(alignment: .leading, spacing: side * 0.045) {
                        bubble("夕方？"); bubble("通勤？").padding(.leading, 16); bubble("街？")
                    }
                    Spacer(minLength: 0)
                }
                head("一般的なイラスト", "見る人で解釈が変わる")
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 22)).frame(height: 54).accessibilityHidden(true)
                if let word = Library.shared.word("wait") {
                    HStack(spacing: 0) {
                        PictureView(word: word, side: side - 16, color: false).padding(8).background(Color.white)
                        VStack(spacing: 2) {
                            Text(word.w).font(.system(size: 36, weight: .heavy))
                            Text("待つ").font(.system(size: 20, weight: .bold))
                        }
                        .foregroundStyle(Color.onSun).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.sun)
                    }
                    .frame(height: side).modifier(Frame()).accessibilityElement(children: .combine)
                    .overlay(alignment: .topLeading) {  // from the words below to the clock
                        Arrow(from: side + 11).stroke(Color(red: 0.91, green: 0.125, blue: 0.165), style: StrokeStyle(lineWidth: (side - 16) * 0.027, lineCap: .round, lineJoin: .round))
                            .frame(width: side - 16, height: side - 16).padding(8).accessibilityHidden(true)
                    }
                }
                head("ピクト", "大事なものを目立たせ直感的に理解する").padding(.top, 18)
                Spacer(minLength: 0)
                Button("学習開始", action: go).buttonStyle(BigButton()).padding(.vertical, 16).accessibilityIdentifier("intro-go")
            }
            .frame(width: w).frame(maxWidth: .infinity)
        }
        .background(Color.white.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }

    private func head(_ a: String, _ b: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(a).font(.system(size: 19, weight: .heavy))
            Text(b).font(.system(size: 14, weight: .bold)).foregroundStyle(Color.sub)
            Spacer(minLength: 0)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(height: 24).padding(.top, 10)
    }
    private func bubble(_ t: String) -> some View {
        Text(t).font(.system(size: 20, weight: .heavy)).lineLimit(1).padding(.horizontal, 14).frame(height: 42).card()
    }
    /// One arc from outside the frame, right above the words, to the clock in the drawing of "wait" (600 by 600). Inside the frame it would pass for a part of the drawing.
    private struct Arrow: Shape {
        let from: CGFloat  // in points, below the top of the drawing
        func path(in r: CGRect) -> Path {
            let z = r.width / 600, from = CGPoint(x: 392, y: from / z), to = CGPoint(x: 312, y: 314)
            let side = CGPoint(x: (from.x + to.x) / 2 - (to.y - from.y) * 0.2, y: (from.y + to.y) / 2 + (to.x - from.x) * 0.2)
            let g = atan2(to.y - side.y, to.x - side.x)
            func wing(_ d: CGFloat) -> CGPoint { CGPoint(x: to.x - 56 * cos(g + d), y: to.y - 56 * sin(g + d)) }
            return Path { p in
                p.move(to: from); p.addQuadCurve(to: to, control: side)
                p.move(to: wing(0.62)); p.addLine(to: to); p.addLine(to: wing(-0.62))
            }.applying(CGAffineTransform(scaleX: z, y: z))
        }
    }
    private struct Frame: ViewModifier {
        func body(content: Content) -> some View {
            content.clipShape(RoundedRectangle(cornerRadius: 16)).overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
        }
    }
}

enum AppInfo {
    /// The name under the icon on the Home Screen.
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "ロゼ"
}
