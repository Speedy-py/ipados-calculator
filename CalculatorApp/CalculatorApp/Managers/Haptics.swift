import UIKit
import CoreHaptics

/// Lightweight haptic feedback with hardware capability detection.
/// iPad models without a Taptic Engine (including iPad 6th gen) never allocate a generator.
enum Haptics {
    private static let isSupported: Bool = {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }()

    private static var generator: UIImpactFeedbackGenerator?
    private static var currentStyle: UIImpactFeedbackGenerator.FeedbackStyle?

    static func prepare() {
        guard isSupported else { return }
        if generator == nil {
            generator = UIImpactFeedbackGenerator(style: .light)
            currentStyle = .light
        }
        generator?.prepare()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard isSupported else { return }
        if generator == nil || currentStyle != style {
            generator = UIImpactFeedbackGenerator(style: style)
            currentStyle = style
        }
        generator?.impactOccurred()
    }
}
