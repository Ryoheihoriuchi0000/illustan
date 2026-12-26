import SwiftUI
import UIKit

/// Draws the lines of pics.txt (the format is described in ios/tools/svg.js) into an image of any size.
enum Drawing {
    private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 600; return c }()

    @MainActor static func image(_ w: Word, side: CGFloat, scale: CGFloat, color: Bool = false, ground: Tone? = nil, look: Art = .plain) -> UIImage {
        let px = max(1, Int((side * scale).rounded()))
        let key = "\(Pictures.shared.key(w))-\(px)" + (color ? "-\(w.id)-\(ground?.hex ?? "")-\(Pictures.shared.version)" : "") + look.rawValue as NSString
        if let i = cache.object(forKey: key) { return i }
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1; f.opaque = true
        let i = UIGraphicsImageRenderer(size: CGSize(width: px, height: px), format: f).image { c in
            (ground.map { UIColor($0.ground) } ?? look.ground).setFill(); c.fill(CGRect(x: 0, y: 0, width: px, height: px))
            c.cgContext.scaleBy(x: CGFloat(px) / 600, y: CGFloat(px) / 600)
            let d = Pictures.shared.text(w)
            draw(String(decoding: d, as: UTF8.self), c.cgContext, color ? Pictures.shared.colors(w, d) : [:], look)
        }
        cache.setObject(i, forKey: key)
        return i
    }

    /// A drawing of "コア". Its yellow is the accent color.
    @MainActor static func core(_ p: String, side: CGFloat, scale: CGFloat, tone: Tone, look: Art = .plain) -> UIImage {
        let px = max(1, Int((side * scale).rounded())), key = "core-\(px)-\(tone.hex)-\(look.rawValue)-\(p)" as NSString
        if let i = cache.object(forKey: key) { return i }
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1; f.opaque = false
        let i = UIGraphicsImageRenderer(size: CGSize(width: px, height: px), format: f).image { c in
            c.cgContext.scaleBy(x: CGFloat(px) / 600, y: CGFloat(px) / 600)
            draw(p.replacingOccurrences(of: "ffd21fff", with: Tone(UIColor(tone.ground)).hex + "ff"), c.cgContext, [:], look)
        }
        cache.setObject(i, forKey: key)
        return i
    }

    static func draw(_ s: String, _ c: CGContext, _ colors: [Int: Substring] = [:], _ look: Art = .plain) {
        func color<S: StringProtocol>(_ h: S) -> CGColor { Self.color(h, look) }
        for (n, line) in s.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            guard let k = line.first else { continue }
            let p = line.dropFirst().split(separator: "|", omittingEmptySubsequences: false)
            switch k {
            case "F" where p.count == 2:
                c.addPath(path(p[1])); c.setFillColor(colors[n].map { color($0 + "ff") } ?? color(p[0])); c.fillPath()
            case "S" where p.count == 6:
                if let f = colors[n] { c.addPath(path(p[5])); c.setFillColor(color(f + "ff")); c.fillPath() }
                c.addPath(path(p[5])); c.setStrokeColor(color(p[0])); c.setLineWidth(num(p[1]))
                c.setLineCap(p[2] == "r" ? .round : p[2] == "s" ? .square : .butt)
                c.setLineJoin(p[3] == "r" ? .round : p[3] == "b" ? .bevel : .miter)
                let d = p[4].split(separator: " ").map(num)
                c.setLineDash(phase: 0, lengths: d.count % 2 == 0 ? d : d + d)
                c.strokePath()
            case "T" where p.count >= 4:
                text(p.dropFirst(3).joined(separator: "|"), size: num(p[1]), m: p[2].split(separator: " ").map(num), color: color(p[0]), c)
            case "C":
                c.saveGState(); c.addPath(path(p[0])); c.clip()
            case "E": c.restoreGState()
            default: break
            }
        }
    }

    private static func num<S: StringProtocol>(_ s: S) -> CGFloat { CGFloat(Double(String(s)) ?? 0) }
    private static func color<S: StringProtocol>(_ h: S, _ look: Art) -> CGColor {
        let v = UInt32(h, radix: 16) ?? 0x111111FF
        func q(_ n: UInt32) -> CGFloat { CGFloat((v >> n) & 255) / 255 }
        if q(24) == q(16), q(16) == q(8), look != .plain { return UIColor(white: look.gray(q(24)), alpha: q(0)).cgColor }
        return UIColor(red: q(24), green: q(16), blue: q(8), alpha: q(0)).cgColor
    }
    private static func text(_ s: String, size: CGFloat, m: [CGFloat], color: CGColor, _ c: CGContext) {
        guard m.count == 6 else { return }
        let font = UIFont(name: "Arial-BoldMT", size: size) ?? .boldSystemFont(ofSize: size)
        let a = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: UIColor(cgColor: color)])
        let l = CTLineCreateWithAttributedString(a), w = CTLineGetTypographicBounds(l, nil, nil, nil)
        c.saveGState()
        c.concatenate(CGAffineTransform(a: m[0], b: m[1], c: m[2], d: m[3], tx: m[4], ty: m[5]))
        c.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        c.textPosition = CGPoint(x: -w / 2, y: 0)
        CTLineDraw(l, c)
        c.restoreGState()
    }
    /// M x y, L x y, C x1 y1 x2 y2 x y and Z, all absolute.
    static func path(_ s: Substring) -> CGPath {
        let r = CGMutablePath()
        var v: [CGFloat] = [], cmd: UInt8 = 0, whole = 0.0, frac = 0.0, neg = false, inNum = false, dot = false
        func endNum() {
            if inNum { v.append(CGFloat(neg ? -whole : whole)) }
            inNum = false; whole = 0; frac = 0; neg = false; dot = false
        }
        func endCmd() {
            endNum()
            switch cmd {
            case 77 where v.count == 2: r.move(to: CGPoint(x: v[0], y: v[1]))
            case 76 where v.count == 2 && !r.isEmpty: r.addLine(to: CGPoint(x: v[0], y: v[1]))
            case 67 where v.count == 6 && !r.isEmpty:
                r.addCurve(to: CGPoint(x: v[4], y: v[5]), control1: CGPoint(x: v[0], y: v[1]), control2: CGPoint(x: v[2], y: v[3]))
            case 90 where !r.isEmpty: r.closeSubpath()
            default: break
            }
            v.removeAll(keepingCapacity: true)
        }
        for b in s.utf8 {
            switch b {
            case 48...57:
                inNum = true
                if dot { frac /= 10; whole += Double(b - 48) * frac } else { whole = whole * 10 + Double(b - 48) }
            case 46: dot = true; frac = 1; inNum = true
            case 45: endNum(); neg = true
            case 32: endNum()
            default: endCmd(); cmd = b
            }
        }
        endCmd()
        return r
    }
}

/// How a drawing looks in the dark.
enum Art: String {
    case plain = "", turned = "-t", dimmed = "-d"
    static let mode: Art = switch ProcessInfo.processInfo.environment["DARKART"] { case "b": .turned; case "c": .dimmed; default: .plain }  // on trial
    var ground: UIColor { UIColor(white: gray(1), alpha: 1) }
    func gray(_ g: CGFloat) -> CGFloat {
        switch self {
        case .plain: g
        case .turned: 0.95 - (g - 17 / 255) * 0.88 / (1 - 17 / 255)  // black lines become white, the paper that of the app
        case .dimmed: g > 0.9 ? 0.8 : g
        }
    }
}
/// Text inside the frame of a drawing: black where the paper stays light.
struct OnArt: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View { content.environment(\.colorScheme, Art.mode == .turned ? scheme : .light) }
}

struct CoreArt: View {
    let p: String
    var side: CGFloat
    var tone = Theme.shared.tone
    @Environment(\.displayScale) private var scale
    @Environment(\.colorScheme) private var scheme
    var body: some View { Image(uiImage: Drawing.core(p, side: side, scale: scale, tone: tone, look: scheme == .dark ? Art.mode : .plain)).resizable().interpolation(.high).frame(width: side, height: side) }
}

struct PictureView: View {
    let word: Word
    var side: CGFloat
    var learned = false  // on the accent color
    var tone = Theme.shared.tone
    var color: Bool?  // nil: in color with Plus
    @Environment(Study.self) private var study
    @Environment(\.displayScale) private var scale
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let c = color ?? study.plus
        let i = Image(uiImage: Drawing.image(word, side: side, scale: scale, color: c, ground: c && learned ? tone : nil, look: scheme == .dark && !learned ? Art.mode : .plain))
            .resizable().interpolation(.high).frame(width: side, height: side)
        if learned && !c { i.colorMultiply(tone.ground) } else { i }
    }
}
