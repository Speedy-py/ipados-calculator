import Foundation

// MARK: - Angle mode

enum AngleMode: String, Codable, CaseIterable {
    case degrees
    case radians

    var shortLabel: String {
        switch self {
        case .degrees: return "DEG"
        case .radians: return "RAD"
        }
    }
}

// MARK: - Binary operators

enum BinaryOperator: String, Equatable, CaseIterable {
    case add = "+"
    case subtract = "-"
    case multiply = "*"
    case divide = "/"
    case power = "^"

    var displaySymbol: String {
        switch self {
        case .add: return "+"
        case .subtract: return "−"
        case .multiply: return "×"
        case .divide: return "÷"
        case .power: return "^"
        }
    }
}

// MARK: - Errors

enum CalcError: Error, Equatable, LocalizedError {
    case divisionByZero
    case invalidExpression
    case mathError
    case overflow

    var errorDescription: String? {
        switch self {
        case .divisionByZero: return "Cannot divide by zero"
        case .invalidExpression: return "Error"
        case .mathError: return "Error"
        case .overflow: return "Error"
        }
    }
}

// MARK: - Scientific keys

enum ScientificKey: Hashable {
    case memoryClear
    case memoryRecall
    case memoryAdd
    case memorySubtract

    case leftParen
    case rightParen
    case angleModeToggle
    case factorial
    case absolute
    case inverse

    case sin, cos, tan
    case asin, acos, atan
    case sinh, cosh, tanh

    case log, ln, log2
    case power
    case square, cube
    case sqrt, cbrt
    case pi, e
    case exp
}

// MARK: - History model

struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let expression: String
    let result: String
    let value: Double
    let date: Date

    init(id: UUID = UUID(), expression: String, result: String, value: Double, date: Date = Date()) {
        self.id = id
        self.expression = expression
        self.result = result
        self.value = value
        self.date = date
    }
}
