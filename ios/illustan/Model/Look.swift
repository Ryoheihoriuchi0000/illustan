import SwiftUI
import UIKit

/// Light, dark, or what the iPhone is set to.
enum Look: Int, CaseIterable {
    case system, light, dark
    static let key = "look"
    var name: String { ["システム", "ライト", "ダーク"][rawValue] }
    /// Set on the windows, so that every page above the first one follows at once.
    @MainActor func apply() {
        let s: UIUserInterfaceStyle = [.unspecified, .light, .dark][rawValue]
        for w in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows) where w.overrideUserInterfaceStyle != s { w.overrideUserInterfaceStyle = s }
    }
}
