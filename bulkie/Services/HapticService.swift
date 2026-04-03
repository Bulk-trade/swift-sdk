import UIKit

@MainActor
enum HapticService {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }

    static func tap() { impact(.light) }
    static func countdown() { impact(.medium) }
    static func launch() { impact(.heavy) }
    static func eject() { impact(.heavy); notification(.success) }
    static func crash() { impact(.rigid); notification(.error) }
}
