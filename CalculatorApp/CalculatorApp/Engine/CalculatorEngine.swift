import Foundation
import Combine

enum CalculatorState: Equatable {
    case idle
    case enteringNumber
    case awaitingOperand
    case evaluated
    case error
}

/// The standard + scientific calculation state machine.
/// Completely independent of SwiftUI views; publishes observable state for the UI.
final class CalculatorEngine: ObservableObject {

    // MARK: - Published state

    @Published private(set) var display: String = "0"
    @Published private(set) var expression: String = ""
    @Published private(set) var activeOperator: BinaryOperator?
    @Published private(set) var state: CalculatorState = .idle
    @Published private(set) var angleMode: AngleMode = .degrees
    @Published private(set) var memory: Double = 0
    @Published private(set) var currentValue: Double = 0
    @Published private(set) var lastError: CalcError?

    /// Invoked whenever '=' produces a successful result.
    var onCalculation: ((HistoryEntry) -> Void)?

    // MARK: - Internal state

    private var committed = ""
    private var entry = ""
    private var lastCompletedExpression = ""
    private var lastCompletedCanonical = ""
    private var repeatOperation: (BinaryOperator, Double)?

    private let maxInputDigits = 12

    // MARK: - Derived UI state

    var showsAC: Bool {
        state == .idle || state == .evaluated || state == .error
    }

    var hasMemory: Bool {
        memory != 0
    }

    // MARK: - Reset

    /// Restores persisted memory without triggering input state changes.
    func restoreMemory(_ value: Double) {
        memory = value.isFinite ? value : 0
    }

    func reset() {
        committed = ""
        entry = ""
        lastCompletedExpression = ""
        lastCompletedCanonical = ""
        repeatOperation = nil
        activeOperator = nil
        display = "0"
        currentValue = 0
        lastError = nil
        state = .idle
        publishExpression()
    }

    func reuseResult(_ value: Double) {
        if state == .error { reset() }
        committed = ""
        lastCompletedExpression = ""
        lastCompletedCanonical = ""
        repeatOperation = nil
        activeOperator = nil
        entry = CalculatorFormatter.raw(value)
        currentValue = value
        display = CalculatorFormatter.formatEntry(entry)
        state = .enteringNumber
        publishExpression()
    }

    // MARK: - Standard input

    func inputDigit(_ digit: Int) {
        precondition((0...9).contains(digit))
        if state == .error { reset() }

        switch state {
        case .evaluated:
            committed = ""
            entry = ""
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil
            entry = String(digit)
            state = .enteringNumber
            activeOperator = nil

        case .enteringNumber:
            if let eIndex = entry.firstIndex(where: { $0 == "e" || $0 == "E" }) {
                let exponent = entry[entry.index(after: eIndex)...]
                if exponent.count < 3 {
                    entry.append(String(digit))
                }
            } else if entry == "0" || entry == "-0" {
                entry = (entry.hasPrefix("-") ? "-" : "") + String(digit)
            } else if digitCount(of: entry) < maxInputDigits {
                entry.append(String(digit))
            }

        case .idle, .awaitingOperand:
            if state == .awaitingOperand && needsImplicitMultiply(committed) {
                committed += "*"
            }
            entry = String(digit)
            state = .enteringNumber
            activeOperator = nil
        }

        currentValue = Double(entry) ?? currentValue
        display = CalculatorFormatter.formatEntry(entry)
        publishExpression()
    }

    func inputDecimal() {
        if state == .error { reset() }

        switch state {
        case .evaluated, .idle, .awaitingOperand:
            if state == .awaitingOperand && needsImplicitMultiply(committed) {
                committed += "*"
            }
            entry = "0."
            state = .enteringNumber
            activeOperator = nil

        case .enteringNumber:
            if !entry.contains(".") && !entry.contains("e") && !entry.contains("E") {
                entry.append(".")
            }
        }

        currentValue = Double(entry) ?? currentValue
        display = CalculatorFormatter.formatEntry(entry)
        publishExpression()
    }

    func inputOperator(_ op: BinaryOperator) {
        if state == .error { reset() }

        // Allow signing a scientific-notation exponent ("1e" + "-" -> "1e-").
        if state == .enteringNumber && (entry.hasSuffix("e") || entry.hasSuffix("E"))
            && (op == .add || op == .subtract) {
            entry.append(op == .add ? "+" : "-")
            display = CalculatorFormatter.formatEntry(entry)
            publishExpression()
            return
        }

        switch state {
        case .awaitingOperand:
            if let last = committed.last, BinaryOperator(rawValue: String(last)) != nil {
                committed.removeLast()
                committed.append(op.rawValue)
                activeOperator = op
                refreshDisplayFromExpression()
                publishExpression()
                return
            }
            if op == .subtract && (committed.hasSuffix("(") || committed.hasSuffix("|")) {
                committed += "-"
                activeOperator = nil
                publishExpression()
                return
            }
            if canFollowWithBinaryOperator(committed) {
                refreshDisplayFromExpression()
                committed.append(op.rawValue)
                activeOperator = op
                publishExpression()
            }
            return

        case .enteringNumber:
            committed += entry
            entry = ""

        case .evaluated:
            committed = CalculatorFormatter.raw(currentValue)
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil

        case .idle:
            committed = "0"

        case .error:
            return
        }

        refreshDisplayFromExpression()
        committed.append(op.rawValue)
        activeOperator = op
        state = .awaitingOperand
        publishExpression()
    }

    func inputEquals() {
        if state == .error { return }

        var full = committed + entry
        let wasAwaitingOperand = state == .awaitingOperand

        if wasAwaitingOperand {
            while let last = full.last, BinaryOperator(rawValue: String(last)) != nil {
                full.removeLast()
            }
            if full.isEmpty { return }
        }

        if state == .evaluated, let repeat = repeatOperation {
            full = CalculatorFormatter.raw(currentValue) + repeat.0.rawValue + CalculatorFormatter.raw(repeat.1)
        }

        let canonical = autoClose(full)
        do {
            let value = try ScientificEvaluator.evaluate(canonical, angleMode: angleMode)
            let formatted = CalculatorFormatter.format(value)
            let pretty = CalculatorFormatter.prettify(canonical)

            if let repeat = findTopLevelRepeatOperation(in: canonical) {
                repeatOperation = repeat
            } else if state != .evaluated {
                repeatOperation = nil
            }

            committed = ""
            entry = ""
            lastCompletedExpression = pretty
            lastCompletedCanonical = canonical
            display = formatted
            currentValue = value
            state = .evaluated
            activeOperator = nil
            lastError = nil
            publishExpression()
            onCalculation?(HistoryEntry(expression: pretty, result: formatted, value: value))
        } catch let error as CalcError {
            setError(error)
            expression = CalculatorFormatter.prettify(canonical)
        } catch {
            setError(.invalidExpression)
            expression = CalculatorFormatter.prettify(canonical)
        }
    }

    func inputClear() {
        if showsAC {
            reset()
            return
        }
        if state == .enteringNumber {
            entry = ""
            if committed.isEmpty {
                display = "0"
                currentValue = 0
                state = .idle
                activeOperator = nil
            } else {
                _ = refreshDisplayFromExpression()
                state = .awaitingOperand
                activeOperator = committed.last.flatMap { BinaryOperator(rawValue: String($0)) }
            }
            publishExpression()
        } else {
            reset()
        }
    }

    func inputBackspace() {
        if state == .error { reset(); return }

        switch state {
        case .evaluated:
            let raw = CalculatorFormatter.raw(currentValue)
            var trimmed = raw
            if trimmed.hasSuffix(")") || trimmed.contains("e") {
                // Scientific-notation results: clear to zero rather than corrupt the mantissa.
                trimmed = "0"
            } else if trimmed.count > 1 {
                trimmed.removeLast()
            } else {
                trimmed = "0"
            }
            if trimmed == "-" || trimmed.isEmpty { trimmed = "0" }
            committed = ""
            entry = trimmed
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil
            currentValue = Double(trimmed) ?? 0
            display = CalculatorFormatter.formatEntry(trimmed)
            state = trimmed == "0" ? .idle : .enteringNumber
            activeOperator = nil
            publishExpression()

        case .enteringNumber:
            if !entry.isEmpty { entry.removeLast() }
            if entry.isEmpty || entry == "-" || entry == "-0" || entry == "0." {
                entry = "0"
                currentValue = 0
                display = "0"
                state = committed.isEmpty ? .idle : .awaitingOperand
                activeOperator = committed.last.flatMap { BinaryOperator(rawValue: String($0)) }
            } else {
                currentValue = Double(entry) ?? currentValue
                display = CalculatorFormatter.formatEntry(entry)
            }
            publishExpression()

        case .awaitingOperand:
            if let last = committed.last, BinaryOperator(rawValue: String(last)) != nil {
                committed.removeLast()
                activeOperator = nil
            }
            if let number = trailingNumberLiteral(in: committed) {
                entry = number
                currentValue = Double(number) ?? currentValue
                state = .enteringNumber
            } else {
                entry = "0"
                currentValue = 0
                state = committed.isEmpty ? .idle : .awaitingOperand
            }
            display = CalculatorFormatter.formatEntry(entry)
            publishExpression()

        case .idle:
            return
        }
    }

    func inputToggleSign() {
        if state == .error { return }

        switch state {
        case .enteringNumber:
            if entry.hasPrefix("-") {
                entry.removeFirst()
            } else {
                entry = "-" + entry
            }
            currentValue = Double(entry) ?? currentValue
            display = CalculatorFormatter.formatEntry(entry)
            publishExpression()

        case .awaitingOperand:
            committed += "-"
            activeOperator = nil
            publishExpression()

        case .idle, .evaluated:
            let negated = -currentValue
            committed = ""
            entry = negated == 0 ? "-0" : CalculatorFormatter.raw(negated)
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil
            currentValue = negated
            display = CalculatorFormatter.formatEntry(entry)
            state = .enteringNumber
            activeOperator = nil
            publishExpression()
        }
    }

    func inputPercent() {
        if state == .error { return }

        switch state {
        case .enteringNumber:
            committed += entry + "%"
            entry = ""

        case .evaluated, .idle:
            committed = CalculatorFormatter.raw(currentValue) + "%"

        case .awaitingOperand:
            return
        }

        refreshDisplayFromExpression()
        state = .awaitingOperand
        activeOperator = nil
        publishExpression()
    }

    // MARK: - Scientific input

    func inputScientific(_ key: ScientificKey) {
        switch key {
        case .memoryClear:
            memory = 0
        case .memoryAdd:
            memory += currentValue
        case .memorySubtract:
            memory -= currentValue
        case .memoryRecall:
            recallMemory()
        case .angleModeToggle:
            angleMode = (angleMode == .degrees) ? .radians : .degrees
            if state == .evaluated && !lastCompletedCanonical.isEmpty,
               let value = try? ScientificEvaluator.evaluate(lastCompletedCanonical, angleMode: angleMode) {
                currentValue = value
                display = CalculatorFormatter.format(value)
            }
        case .leftParen, .rightParen, .pi, .e,
             .sin, .cos, .tan, .asin, .acos, .atan, .sinh, .cosh, .tanh,
             .log, .ln, .log2, .sqrt, .cbrt:
            insertPrefix(key)
        case .square, .cube, .factorial, .inverse, .absolute:
            applyPostfix(key)
        case .power:
            inputOperator(.power)
        case .exp:
            inputExponent()
        }
    }

    // MARK: - Scientific helpers

    private func recallMemory() {
        if state == .error { reset() }
        if state == .evaluated || state == .idle {
            committed = ""
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil
        } else if state == .awaitingOperand && needsImplicitMultiply(committed) {
            committed += "*"
        }
        entry = CalculatorFormatter.raw(memory)
        currentValue = memory
        display = CalculatorFormatter.formatEntry(entry)
        state = .enteringNumber
        activeOperator = nil
        publishExpression()
    }

    private func insertPrefix(_ key: ScientificKey) {
        if state == .error { reset() }

        if key == .rightParen {
            if state == .enteringNumber {
                committed += entry
                entry = ""
            }
            var open = 0
            for c in committed {
                if c == "(" { open += 1 } else if c == ")" { open -= 1 }
            }
            guard open > 0 else { return }
            committed += ")"
            refreshDisplayFromExpression()
            state = .awaitingOperand
            activeOperator = nil
            publishExpression()
            return
        }

        if state == .enteringNumber {
            committed += entry
            entry = ""
        } else if state == .evaluated {
            committed = ""
            lastCompletedExpression = ""
            lastCompletedCanonical = ""
            repeatOperation = nil
        }

        if needsImplicitMultiply(committed) {
            committed += "*"
        }

        switch key {
        case .leftParen: committed += "("
        case .pi: committed += "π"
        case .e: committed += "e"
        case .sin: committed += "sin("
        case .cos: committed += "cos("
        case .tan: committed += "tan("
        case .asin: committed += "asin("
        case .acos: committed += "acos("
        case .atan: committed += "atan("
        case .sinh: committed += "sinh("
        case .cosh: committed += "cosh("
        case .tanh: committed += "tanh("
        case .log: committed += "log("
        case .ln: committed += "ln("
        case .log2: committed += "log2("
        case .sqrt: committed += "√("
        case .cbrt: committed += "∛("
        default: break
        }

        _ = refreshDisplayFromExpression()
        state = .awaitingOperand
        activeOperator = nil
        publishExpression()
    }

    private func applyPostfix(_ key: ScientificKey) {
        if state == .error { return }

        let base: String
        switch state {
        case .enteringNumber:
            base = committed + entry
        case .evaluated, .idle:
            base = CalculatorFormatter.raw(currentValue)
        case .awaitingOperand:
            guard let last = committed.last, BinaryOperator(rawValue: String(last)) == nil else { return }
            base = autoClose(committed)
        }

        let expr: String
        switch key {
        case .square: expr = autoClose(base) + "²"
        case .cube: expr = autoClose(base) + "³"
        case .factorial: expr = autoClose(base) + "!"
        case .inverse: expr = autoClose(base) + "⁻¹"
        case .absolute: expr = "|" + autoClose(base) + "|"
        default: return
        }

        do {
            let value = try ScientificEvaluator.evaluate(expr, angleMode: angleMode)
            committed = ""
            entry = ""
            lastCompletedExpression = CalculatorFormatter.prettify(expr)
            lastCompletedCanonical = expr
            currentValue = value
            display = CalculatorFormatter.format(value)
            state = .evaluated
            activeOperator = nil
            lastError = nil
            repeatOperation = nil
            publishExpression()
        } catch let error as CalcError {
            setError(error)
            expression = CalculatorFormatter.prettify(expr)
        } catch {
            setError(.invalidExpression)
        }
    }

    private func inputExponent() {
        if state == .error { reset() }
        switch state {
        case .evaluated, .idle, .awaitingOperand:
            if state == .awaitingOperand && needsImplicitMultiply(committed) {
                committed += "*"
            }
            entry = "1e"
        case .enteringNumber:
            if !entry.contains("e") && !entry.contains("E") {
                entry += "e"
            }
        }
        currentValue = Double(entry) ?? currentValue
        display = CalculatorFormatter.formatEntry(entry)
        state = .enteringNumber
        activeOperator = nil
        publishExpression()
    }

    // MARK: - Expression helpers

    private func publishExpression() {
        if state == .evaluated {
            expression = lastCompletedExpression
        } else if state == .error {
            // Error expression is set explicitly where the failing expression is known.
            if expression.isEmpty {
                expression = CalculatorFormatter.prettify(committed + entry)
            }
        } else {
            expression = CalculatorFormatter.prettify(committed + entry)
        }
    }

    private func setError(_ error: CalcError) {
        lastError = error
        state = .error
        activeOperator = nil
        display = "Error"
        expression = ""
    }

    /// Evaluates the current expression for the live result line without committing it.
    @discardableResult
    private func refreshDisplayFromExpression() -> String {
        var candidate = autoClose(committed + entry)
        // A trailing operator means the expression is mid-entry: evaluate its prefix.
        while let last = candidate.last, BinaryOperator(rawValue: String(last)) != nil {
            candidate.removeLast()
        }
        guard !candidate.isEmpty else { return display }
        do {
            let value = try ScientificEvaluator.evaluate(candidate, angleMode: angleMode)
            currentValue = value
            display = CalculatorFormatter.format(value)
        } catch {
            // Incomplete expression keeps the current display.
        }
        return display
    }

    private func needsImplicitMultiply(_ text: String) -> Bool {
        guard let last = text.last else { return false }
        if text.hasSuffix("e+") || text.hasSuffix("e-") { return false }
        switch last {
        case ")", "π", "!", "²", "³", "%", "e", "E", "¹": return true
        default: return false
        }
    }

    private func canFollowWithBinaryOperator(_ text: String) -> Bool {
        guard let last = text.last else { return false }
        if text.hasSuffix("e+") || text.hasSuffix("e-") { return false }
        return needsImplicitMultiply(text) || last.isNumber
    }

    private func digitCount(of text: String) -> Int {
        text.filter(\.isNumber).count
    }

    private func autoClose(_ expression: String) -> String {
        var stack: [Character] = []
        for c in expression {
            if c == "(" || c == "|" {
                stack.append(c)
            } else if c == ")", stack.last == "(" {
                stack.removeLast()
            } else if c == "|", stack.last == "|" {
                stack.removeLast()
            }
        }
        var result = expression
        while let open = stack.popLast() {
            result.append(open == "(" ? ")" : "|")
        }
        return result
    }

    private func trailingNumberLiteral(in text: String) -> String? {
        let chars = Array(text)
        var i = chars.count - 1
        while i >= 0 && (chars[i].isNumber || chars[i] == ".") { i -= 1 }
        let numberStart = i + 1
        guard numberStart < chars.count else { return nil }
        return String(chars[numberStart...])
    }

    /// Extracts the final top-level binary operation for repeated equals.
    private func findTopLevelRepeatOperation(in expression: String) -> (BinaryOperator, Double)? {
        let chars = Array(expression)
        var depth = 0
        var operatorIndex: Int?
        for (index, c) in chars.enumerated() {
            if c == "(" || c == "|" { depth += 1 }
            else if c == ")" || c == "|" { depth -= 1 }
            else if depth == 0, let op = BinaryOperator(rawValue: String(c)) {
                if index > 0 && !isOperatorCharacter(chars[index - 1]) {
                    operatorIndex = index
                }
            }
        }
        guard let index = operatorIndex, let op = BinaryOperator(rawValue: String(chars[index])) else {
            return nil
        }
        let rhs = String(chars[(index + 1)...])
        guard let value = Double(rhs), value.isFinite else { return nil }
        return (op, value)
    }

    private func isOperatorCharacter(_ c: Character) -> Bool {
        BinaryOperator(rawValue: String(c)) != nil || c == "(" || c == "|"
    }
}
