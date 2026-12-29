import SwiftUI

/// The 4 x 5 standard keypad from the reference screenshot.
struct StandardKeypad: View {
    @ObservedObject var engine: CalculatorEngine
    let diameter: CGFloat
    let spacing: CGFloat

    private var rowSpacing: CGFloat { spacing * 1.2 }
    private var numberFont: CGFloat { diameter * 0.42 }
    private var utilityFont: CGFloat { diameter * 0.36 }
    private var operatorFont: CGFloat { diameter * 0.44 }

    var body: some View {
        VStack(spacing: rowSpacing) {
            // ⌫  AC  %  ÷
            HStack(spacing: spacing) {
                CalculatorButton(
                    title: "",
                    symbol: "delete.left",
                    kind: .utility,
                    diameter: diameter,
                    fontSize: diameter * 0.34,
                    accessibilityLabel: "Backspace"
                ) { engine.inputBackspace() }

                CalculatorButton(
                    title: engine.showsAC ? "AC" : "C",
                    kind: .utility,
                    diameter: diameter,
                    fontSize: utilityFont,
                    accessibilityLabel: engine.showsAC ? "All Clear" : "Clear"
                ) { engine.inputClear() }

                CalculatorButton(
                    title: "%",
                    kind: .utility,
                    diameter: diameter,
                    fontSize: utilityFont
                ) { engine.inputPercent() }

                operatorButton(.divide, title: "÷", label: "Divide")
            }

            // 7  8  9  ×
            digitRow([7, 8, 9], trailing: operatorButton(.multiply, title: "×", label: "Multiply"))

            // 4  5  6  −
            digitRow([4, 5, 6], trailing: operatorButton(.subtract, title: "−", label: "Subtract"))

            // 1  2  3  +
            digitRow([1, 2, 3], trailing: operatorButton(.add, title: "+", label: "Add"))

            // +/−  0  .  =
            HStack(spacing: spacing) {
                CalculatorButton(
                    title: "+/−",
                    kind: .number,
                    diameter: diameter,
                    fontSize: diameter * 0.33,
                    accessibilityLabel: "Positive Negative"
                ) { engine.inputToggleSign() }

                CalculatorButton(title: "0", kind: .number, diameter: diameter, fontSize: numberFont) {
                    engine.inputDigit(0)
                }

                CalculatorButton(
                    title: ".",
                    kind: .number,
                    diameter: diameter,
                    fontSize: numberFont,
                    accessibilityLabel: "Decimal Point"
                ) { engine.inputDecimal() }

                CalculatorButton(
                    title: "=",
                    kind: .operatorButton,
                    diameter: diameter,
                    fontSize: operatorFont,
                    accessibilityLabel: "Equals"
                ) { engine.inputEquals() }
            }
        }
    }

    private func digitRow(_ digits: [Int], trailing: some View) -> some View {
        HStack(spacing: spacing) {
            ForEach(digits, id: \.self) { digit in
                CalculatorButton(
                    title: String(digit),
                    kind: .number,
                    diameter: diameter,
                    fontSize: numberFont,
                    accessibilityLabel: String(digit)
                ) { engine.inputDigit(digit) }
            }
            trailing
        }
    }

    private func operatorButton(_ op: BinaryOperator, title: String, label: String) -> some View {
        let selected = engine.activeOperator == op
        return CalculatorButton(
            title: title,
            kind: selected ? .operatorSelected : .operatorButton,
            diameter: diameter,
            fontSize: operatorFont,
            accessibilityLabel: label
        ) { engine.inputOperator(op) }
    }
}
