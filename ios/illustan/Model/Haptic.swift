import AudioToolbox
import SwiftUI
import UIKit

/// Everything the app lets the hand feel. The iPhone's own setting for system haptics turns all of it off.
@MainActor
enum Haptic {
    case tap      // a small button, a row
    case main     // a large button
    case pick     // one of several: tab, folder, plan, month, a number of the wheel
    case back     // close, back, put away, cancel
    case sound    // speech
    case hint     // two pictures fade
    case star     // a star is put on
    case learned  // 習得済み
    case edge     // a card is far enough to let go
    case throwCard
    case right, wrong
    case done     // today's words are finished, Plus is bought
    case warn     // before something is erased, or it did not work
    case erase

    private static let light = UIImpactFeedbackGenerator(style: .light), medium = UIImpactFeedbackGenerator(style: .medium), heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let soft = UIImpactFeedbackGenerator(style: .soft), rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let select = UISelectionFeedbackGenerator(), notice = UINotificationFeedbackGenerator()

    func play() {
        switch self {
        case .tap: Self.light.impactOccurred()
        case .main: Self.medium.impactOccurred()
        case .pick: Self.select.selectionChanged(); Self.select.prepare()
        case .back: Self.soft.impactOccurred(intensity: 0.7)
        case .sound: Self.soft.impactOccurred()
        case .hint: run([(0, Self.soft, 0.5), (0.09, Self.soft, 0.9)])
        case .star: run([(0, Self.light, 0.6), (0.08, Self.rigid, 1)])
        case .learned: run([(0, Self.rigid, 0.7), (0.1, Self.medium, 1)])
        case .edge: Self.rigid.impactOccurred(intensity: 0.8)
        case .throwCard: Self.medium.impactOccurred(intensity: 0.8)
        case .right: Self.notice.notificationOccurred(.success)
        case .wrong: Self.notice.notificationOccurred(.error)
        case .done:
            run([(0, Self.light, 0.5), (0.1, Self.light, 0.8), (0.2, Self.medium, 0.9), (0.32, Self.heavy, 1)])
            Task { try? await Task.sleep(for: .seconds(0.5)); Self.notice.notificationOccurred(.success) }
        case .warn: Self.notice.notificationOccurred(.warning)
        case .erase: run([(0, Self.heavy, 1), (0.12, Self.heavy, 0.6)])
        }
    }
    private func run(_ beats: [(at: Double, with: UIImpactFeedbackGenerator, force: CGFloat)]) {
        Task {
            var now = 0.0
            for b in beats {
                if b.at > now { try? await Task.sleep(for: .seconds(b.at - now)); now = b.at }
                b.with.impactOccurred(intensity: b.force)
            }
        }
    }
}

/// A button without a look of its own, which is felt when it does something. nil: the action itself is felt.
struct Touch: PrimitiveButtonStyle {
    var feel: Haptic? = .tap
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) { feel?.play(); configuration.trigger() } label: { configuration.label }.buttonStyle(.plain)
    }
}

/// The sound and the feel of an answer. The switch on the side of the iPhone silences the sound, as with every short sound of the system.
@MainActor
enum Ding {
    static let length = 0.45  // seconds until something else can be heard
    private static let right = load("right"), wrong = load("wrong")
    private static func load(_ n: String) -> SystemSoundID {
        var id: SystemSoundID = 0
        if let u = Bundle.main.url(forResource: n, withExtension: "wav") { AudioServicesCreateSystemSoundID(u as CFURL, &id) }
        return id
    }
    static func play(_ ok: Bool) {
        AudioServicesPlaySystemSound(ok ? right : wrong)
        (ok ? Haptic.right : .wrong).play()
    }
}
