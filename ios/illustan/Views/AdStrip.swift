import GoogleMobileAds
import SwiftUI

/// The strip under the tabs. Without Plus only.
struct AdStrip: View {
    @Environment(Ads.self) private var ads
    @State private var width: CGFloat = 0
    var body: some View {
        if ads.canShow {
            let size = currentOrientationAnchoredAdaptiveBanner(width: max(320, width))
            ZStack { if width > 0 { Strip(size: size).frame(width: size.size.width, height: size.size.height).id(Int(width)) } }
                .frame(maxWidth: .infinity).frame(height: width > 0 ? size.size.height : 50).background(Color.white)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .accessibilityIdentifier("ad-strip")
        }
    }
}

private struct Strip: UIViewRepresentable {
    let size: AdSize
    func makeUIView(context: Context) -> BannerView {
        let v = BannerView(adSize: size)
        v.adUnitID = Ads.Unit.banner
        v.rootViewController = Ads.root
        v.load(Request())
        return v
    }
    func updateUIView(_ v: BannerView, context: Context) {}
}
