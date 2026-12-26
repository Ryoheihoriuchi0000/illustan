import SwiftUI

/// Shown once, before the first study: an ordinary illustration (ios/tools/scene.svg) and the drawing of the app for the same word.
struct IntroView: View {
    let go: () -> Void

    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, 420) - 48
            let side = max(110, min(206, w - 146, (g.size.height - 306) / 2))  // 306: everything but the two pictures
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Text("\(AppInfo.name)の絵はピクト").font(.system(size: 28, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(height: 36).padding(.bottom, 24).accessibilityAddTraits(.isHeader)
                head("一般的なイラスト", "見る人で解釈が変わる")
                HStack(spacing: 14) {
                    Image("scene").resizable().interpolation(.high).frame(width: side, height: side).modifier(Frame())
                        .accessibilityLabel("夕方の街のバス停に、かばんを持った人と猫がいるイラスト")
                    VStack(alignment: .leading, spacing: side * 0.045) {
                        bubble("夕方？"); bubble("通勤？").padding(.leading, 16); bubble("街？")
                    }
                    Spacer(minLength: 0)
                }
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 22)).frame(height: 54).accessibilityHidden(true)
                head("ピクト", "意味だけを描く")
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
                }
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
            Text(b).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.sub)
            Spacer(minLength: 0)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(height: 24).padding(.bottom, 10)
    }
    private func bubble(_ t: String) -> some View {
        Text(t).font(.system(size: 20, weight: .heavy)).lineLimit(1).padding(.horizontal, 14).frame(height: 42).card()
    }
    private struct Frame: ViewModifier {
        func body(content: Content) -> some View {
            content.clipShape(RoundedRectangle(cornerRadius: 16)).overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.ink, lineWidth: 3) }
        }
    }
}

enum AppInfo {
    /// The name under the icon on the Home Screen.
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "illustan"
}
