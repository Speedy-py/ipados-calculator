import SwiftUI

struct DisplayView: View {
    let expression: String
    let result: String
    let hasMemory: Bool
    let isRegular: Bool

    private var resultFontSize: CGFloat {
        let base: CGFloat = isRegular ? 84 : 64
        let excess = max(0, result.count - (isRegular ? 10 : 9))
        return max(30, base - CGFloat(excess) * 4)
    }

    private var expressionFontSize: CGFloat {
        isRegular ? 32 : 28
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: isRegular ? 8 : 6) {
            if hasMemory {
                Text("M")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(CalculatorTheme.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(expression.isEmpty ? " " : expression)
                .font(.system(size: expressionFontSize, weight: .light))
                .foregroundColor(CalculatorTheme.historyText)
                .opacity(expression.isEmpty ? 0 : 1)
                .minimumScaleFactor(0.45)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .trailing)

            Text(result)
                .font(.system(size: resultFontSize, weight: .light))
                .foregroundColor(.white)
                .minimumScaleFactor(0.32)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityIdentifier("calculator.result")
        }
        .padding(.horizontal, isRegular ? 4 : 2)
    }
}
