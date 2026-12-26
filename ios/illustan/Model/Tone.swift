import SwiftUI
import UIKit

/// The accent color, with the color of the text on it and the lighter one behind black drawings.
struct Tone: Equatable {
    let hex: String
    static let first = "FFD21F"
    /// Colors announced for 2027 (Pantone, JAFCA, WGSN and Coloro, Pinterest), after the yellow of the app.
    static let presets: [(name: String, hex: String)] = [
        ("黄色", first), ("アクア", "85CED1"), ("青", "2137BF"), ("赤紫", "6F075E"), ("オレンジ", "FF5C34"), ("ピンク", "DFA0BE"),
        ("オリーブ", "A2A052"), ("黄緑", "E9F056"), ("セージ", "AEB8A0"), ("ラベンダー", "C7BCDC"), ("深緑", "07504A"),
    ]
    init(_ hex: String) { self.hex = UInt32(hex, radix: 16) != nil && hex.count == 6 ? hex.uppercased() : Self.first }
    init(_ c: UIColor) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: nil)
        hex = [r, g, b].map { String(format: "%02X", Int((min(1, max(0, $0)) * 255).rounded())) }.joined()  // a color outside sRGB comes to its edge
    }
    var name: String { Self.presets.first { $0.hex == hex }?.name ?? "自分で選んだ色" }

    private var rgb: [Double] { let v = UInt32(hex, radix: 16) ?? 0; return [16, 8, 0].map { Double((v >> $0) & 255) / 255 } }
    private static func light(_ c: [Double]) -> Double {
        let l = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
    }
    /// How far the color is from the black of the lines (1 is no difference).
    private static func fromInk(_ c: [Double]) -> Double { (light(c) + 0.05) / (light([17, 17, 17].map { $0 / 255 }) + 0.05) }
    private static func color(_ c: [Double]) -> Color { Color(red: c[0], green: c[1], blue: c[2]) }

    var color: Color { Self.color(rgb) }
    var text: Color { let c = rgb; return Self.fromInk(c) >= 1.05 / (Self.light(c) + 0.05) ? .night : .white }
    /// Behind a drawing the lines have to stay readable, so a dark color gets lighter until they are.
    var ground: Color {
        let c = rgb
        for i in 0...20 {
            let t = Double(i) / 20, m = c.map { $0 + (1 - $0) * t }
            if Self.fromInk(m) >= 6 { return Self.color(m) }
        }
        return .white
    }
}

/// The accent color in use. Screens that read it are drawn again when it changes.
@Observable final class Theme {
    static let shared = Theme()
    var tone = Tone(Tone.first)
}
