import SwiftUI

enum CalculatorButtonKind {
    case number
    case utility
    case operatorButton
    case operatorSelected
    case scientific
    case scientificActive
    case memory

    var backgroundColor: Color {
        switch self {
        case .number: return CalculatorTheme.number
        case .utility: return CalculatorTheme.utility
        case .operatorButton: return CalculatorTheme.orange
        case .operatorSelected: return .white
        case .scientific, .scientificActive: return CalculatorTheme.scientific
        case .memory: return CalculatorTheme.memory
        }
    }

    var foregroundColor: Color {
        switch self {
        case .operatorSelected: return CalculatorTheme.activeOperatorText
        case .scientificActive: return CalculatorTheme.orange
        default: return .white
        }
    }
}

/// Circular calculator key with native touch feedback and haptics.
struct CalculatorButton: View {
    let title: String
    let symbol: String?
    let kind: CalculatorButtonKind
    let diameter: CGFloat
    let fontSize: CGFloat
    let accessibilityLabel: String
    let action: () -> Void

    init(
        title: String,
        symbol: String? = nil,
        kind: CalculatorButtonKind,
        diameter: CGFloat,
        fontSize: CGFloat? = nil,
        accessibilityLabel: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.kind = kind
        self.diameter = diameter
        self.fontSize = fontSize ?? diameter * 0.40
        self.accessibilityLabel = accessibilityLabel ?? title
        self.action = action
    }

    var body: some View {
        Button {
            Haptics.impact()
            action()
        } label: {
            Group {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: fontSize, weight: .regular))
                } else {
                    Text(title)
                        .font(.system(size: fontSize, weight: .regular))
                }
            }
            .foregroundColor(kind.foregroundColor)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(kind.backgroundColor))
            .contentShape(Circle())
        }
        .buttonStyle(CalculatorPressStyle())
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }
}
