import SwiftUI
import UIKit

/// Apple's tab bar: the icon of the chosen tab has the accent color, its word stays black (white in the dark), because the gray under it does not take a color.
enum TabLook {
    @MainActor static func apply(_ tone: Tone) {
        let a = UITabBarAppearance()
        a.configureWithDefaultBackground()
        for i in [a.stackedLayoutAppearance, a.inlineLayoutAppearance, a.compactInlineLayoutAppearance] {
            i.selected.iconColor = UIColor(tone.color); i.selected.titleTextAttributes = [.foregroundColor: UIColor(Color.ink)]
        }
        UITabBar.appearance().standardAppearance = a; UITabBar.appearance().scrollEdgeAppearance = a
        func bars(_ v: UIView) -> [UITabBar] { (v as? UITabBar).map { [$0] } ?? v.subviews.flatMap(bars) }
        for s in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) { for b in s.windows.flatMap(bars) { b.standardAppearance = a; b.scrollEdgeAppearance = a } }
    }
}
