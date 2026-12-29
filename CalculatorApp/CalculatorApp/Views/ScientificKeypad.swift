import SwiftUI

enum ScientificKeyDisplay {
    static func title(_ key: ScientificKey, angleMode: AngleMode) -> String {
        switch key {
        case .memoryClear: return "MC"
        case .memoryRecall: return "MR"
        case .memoryAdd: return "M+"
        case .memorySubtract: return "M−"
        case .leftParen: return "("
        case .rightParen: return ")"
        case .angleModeToggle: return angleMode.shortLabel
        case .factorial: return "x!"
        case .absolute: return "|x|"
        case .inverse: return "1/x"
        case .sin: return "sin"
        case .cos: return "cos"
        case .tan: return "tan"
        case .asin: return "sin⁻¹"
        case .acos: return "cos⁻¹"
        case .atan: return "tan⁻¹"
        case .sinh: return "sinh"
        case .cosh: return "cosh"
        case .tanh: return "tanh"
        case .log: return "log"
        case .ln: return "ln"
        case .log2: return "log₂"
        case .power: return "xʸ"
        case .square: return "x²"
        case .cube: return "x³"
        case .sqrt: return "√x"
        case .cbrt: return "∛x"
        case .pi: return "π"
        case .e: return "e"
        case .exp: return "EXP"
        }
    }

    static func kind(_ key: ScientificKey, angleMode: AngleMode, engine: CalculatorEngine) -> CalculatorButtonKind {
        if key == .power && engine.activeOperator == .power { return .operatorSelected }
        if key == .angleModeToggle { return angleMode == .radians ? .scientificActive : .scientific }
        switch key {
        case .memoryClear, .memoryRecall, .memoryAdd, .memorySubtract: return .memory
        default: return .scientific
        }
    }
}

/// 6 columns x 5 rows scientific panel shown beside the standard keypad on iPad / landscape.
struct ScientificGrid: View {
    @ObservedObject var engine: CalculatorEngine
    let diameter: CGFloat
    let spacing: CGFloat

    private static let rows: [[ScientificKey]] = [
        [.memoryClear, .memoryRecall, .memoryAdd, .memorySubtract, .leftParen, .rightParen],
        [.sin, .cos, .tan, .asin, .acos, .atan],
        [.sinh, .cosh, .tanh, .angleModeToggle, .factorial, .absolute],
        [.log, .ln, .log2, .power, .square, .cube],
        [.sqrt, .cbrt, .inverse, .pi, .e, .exp]
    ]

    var body: some View {
        VStack(spacing: spacing * 1.2) {
            ForEach(Self.rows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { key in
                        scientificButton(key)
                    }
                }
            }
        }
    }

    private func scientificButton(_ key: ScientificKey) -> some View {
        let title = ScientificKeyDisplay.title(key, angleMode: engine.angleMode)
        let fontSize = max(10, title.count <= 3 ? diameter * 0.30 : diameter * 0.24)
        return CalculatorButton(
            title: title,
            kind: ScientificKeyDisplay.kind(key, angleMode: engine.angleMode, engine: engine),
            diameter: diameter,
            fontSize: fontSize,
            accessibilityLabel: title
        ) { engine.inputScientific(key) }
    }
}

/// 3 rows x 10 columns horizontally scrollable scientific strip for narrow portrait screens.
struct ScientificStrip: View {
    @ObservedObject var engine: CalculatorEngine
    let diameter: CGFloat
    let spacing: CGFloat

    private static let rows: [[ScientificKey]] = [
        [.memoryClear, .memoryRecall, .memoryAdd, .memorySubtract, .angleModeToggle,
         .leftParen, .rightParen, .factorial, .absolute, .inverse],
        [.sin, .cos, .tan, .asin, .acos, .atan, .sinh, .cosh, .tanh, .square],
        [.log, .ln, .log2, .power, .cube, .sqrt, .cbrt, .pi, .e, .exp]
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(spacing: spacing * 1.1) {
                ForEach(Self.rows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(row, id: \.self) { key in
                            scientificButton(key)
                        }
                    }
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: diameter * 3 + spacing * 2.2)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func scientificButton(_ key: ScientificKey) -> some View {
        let title = ScientificKeyDisplay.title(key, angleMode: engine.angleMode)
        let fontSize = max(10, title.count <= 3 ? diameter * 0.30 : diameter * 0.24)
        return CalculatorButton(
            title: title,
            kind: ScientificKeyDisplay.kind(key, angleMode: engine.angleMode, engine: engine),
            diameter: diameter,
            fontSize: fontSize,
            accessibilityLabel: title
        ) { engine.inputScientific(key) }
    }
}
