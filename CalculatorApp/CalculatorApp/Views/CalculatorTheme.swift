import SwiftUI

/// Apple Calculator color palette, matched to the reference screenshot.
enum CalculatorTheme {
    static let background = Color.black
    static let number = Color(white: 0.20)            // #333333
    static let utility = Color(white: 0.647)          // #A5A5A5
    static let orange = Color(red: 1.0, green: 0.584, blue: 0.0) // #FF9500
    static let activeOperatorText = Color(red: 1.0, green: 0.584, blue: 0.0)
    static let historyText = Color(white: 0.575)      // #939393
    static let headerButton = Color(white: 0.17)      // #2B2B2B
    static let scientific = Color(white: 0.20)        // #333333
    static let memory = Color(white: 0.16)            // #292929
    static let separator = Color(white: 0.14)
}

/// Lightweight, old-device-friendly press animation.
struct CalculatorPressStyle: ButtonStyle {
    var scale: CGFloat = 0.93

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
