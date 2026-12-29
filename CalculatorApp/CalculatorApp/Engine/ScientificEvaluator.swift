import Foundation
import Darwin

/// Standalone mathematical expression evaluator.
///
/// Supports:
/// - `+ - * / ^` with standard precedence and right-associative exponentiation
/// - implicit multiplication (`2π`, `2(3+4)`, `3sin(30)`, `(1+2)(3+4)`)
/// - parentheses and absolute-value bars `|x|`
/// - postfix `!`, `²`, `³`, `⁻¹`, `%`
/// - scientific notation literals (`1.5e-8`)
/// - trigonometric, inverse trigonometric, hyperbolic, logarithmic and root functions
/// - Apple-style contextual percentages via `resolvePercents(_:)`
///
/// Pure Foundation only; no UI or private APIs. Safe to call from unit tests.
enum ScientificEvaluator {

    // MARK: - Public API

    static func evaluate(_ expression: String, angleMode: AngleMode = .degrees) throws -> Double {
        let resolved = resolvePercents(expression)
        let tokens = try tokenize(resolved)
        let parser = Parser(tokens: tokens, angleMode: angleMode)
        return try parser.parse()
    }

    /// Rewrites contextual percentages before evaluation.
    ///
    /// `200+10%` -> `200+(200*10/100)` (10% of the running base)
    /// `200-10%` -> `200-(200*10/100)`
    /// `200×10%` -> `200*(10/100)`
    /// `10%`     -> `(10/100)`
    static func resolvePercents(_ expression: String) -> String {
        var chars = Array(expression)
        var i = chars.count - 1
        while i >= 0 {
            if chars[i] == "%" {
                var j = i - 1
                while j >= 0 && chars[j] == " " { j -= 1 }
                let numEnd = j + 1
                var start = j
                while start >= 0 && isNumberChar(chars[start]) { start -= 1 }
                // Extend across a scientific-notation exponent, e.g. 1.5e+10%.
                if start >= 0 && (chars[start] == "+" || chars[start] == "-")
                    && start >= 2 && (chars[start - 1] == "e" || chars[start - 1] == "E")
                    && isNumberChar(chars[start - 2]) {
                    start -= 2
                    while start >= 0 && isNumberChar(chars[start]) { start -= 1 }
                }
                let numStart = start + 1

                if numStart < numEnd {
                    let number = String(chars[numStart..<numEnd])
                    var opIndex = numStart - 1
                    while opIndex >= 0 && chars[opIndex] == " " { opIndex -= 1 }
                    let op: Character? = opIndex >= 0 ? chars[opIndex] : nil
                    let replacement: String
                    if (op == "+" || op == "-"), let left = leftOperandEnding(at: opIndex - 1, in: chars), !left.isEmpty {
                        replacement = "(\(left)*\(number)/100)"
                    } else {
                        replacement = "(\(number)/100)"
                    }
                    chars.replaceSubrange(numStart...i, with: Array(replacement))
                    i = numStart + replacement.count - 1
                } else {
                    // Percent applied to a non-literal primary, e.g. (2+3)%.
                    var start = j
                    var depth = 0
                    while start >= 0 {
                        let c = chars[start]
                        if c == ")" { depth += 1 }
                        else if c == "(" {
                            depth -= 1
                            if depth == 0 { break }
                        } else if depth == 0 && isOperator(c) { break }
                        start -= 1
                    }
                    let primaryStart = depth == 0 ? start + 1 : start
                    if primaryStart <= j {
                        let primary = String(chars[primaryStart...j])
                        chars.replaceSubrange(primaryStart...i, with: Array("(\(primary)/100)"))
                        i = primaryStart
                    }
                }
            }
            i -= 1
        }
        return String(chars)
    }

    // MARK: - Percent helpers

    /// Only ASCII digits belong to numeric literals; Unicode superscripts are postfix operators.
    private static func isASCIIDigit(_ c: Character) -> Bool {
        guard c.unicodeScalars.count == 1, let scalar = c.unicodeScalars.first else { return false }
        return scalar.value >= 48 && scalar.value <= 57
    }

    private static func isNumberChar(_ c: Character) -> Bool {
        isASCIIDigit(c) || c == "."
    }

    private static func isOperator(_ c: Character) -> Bool {
        switch c {
        case "+", "-", "−", "*", "×", "/", "÷", "^", "(", "|", " ": return true
        default: return false
        }
    }

    /// Finds the primary operand directly preceding an additive operator.
    private static func leftOperandEnding(at end: Int, in chars: [Character]) -> String? {
        var i = end
        while i >= 0 && chars[i] == " " { i -= 1 }
        guard i >= 0 else { return nil }

        if chars[i] == ")" {
            var depth = 0
            var start = i
            while start >= 0 {
                if chars[start] == ")" { depth += 1 }
                else if chars[start] == "(" {
                    depth -= 1
                    if depth == 0 { break }
                }
                start -= 1
            }
            guard depth == 0 else { return nil }
            return String(chars[start...i])
        }

        var start = i
        while start >= 0 {
            let c = chars[start]
            if c.isNumber || c == "." || c == "²" || c == "³" || c == "⁻" || c == "¹"
                || c == "!" || c == "π" || c.isLetter {
                start -= 1
            } else {
                break
            }
        }
        let candidate = String(chars[(start + 1)...i])
        return candidate.isEmpty ? nil : candidate
    }

    // MARK: - Lexer

    private enum Token: Equatable {
        case number(Double)
        case ident(String)
        case plus, minus, times, divide, power
        case leftParen, rightParen, pipe
        case factorial, square, cube, inverse, percent
    }

    private static func tokenize(_ input: String) throws -> [Token] {
        let chars = Array(input)
        var tokens: [Token] = []
        var i = 0

        while i < chars.count {
            let c = chars[i]
            if c == " " || c == "\t" || c == "\n" {
                i += 1
                continue
            }

            if isASCIIDigit(c) || c == "." {
                var text = ""
                while i < chars.count && (isASCIIDigit(chars[i]) || chars[i] == ".") {
                    text.append(chars[i])
                    i += 1
                }
                // Scientific notation exponent: 1.5e-8, 2E+10, but not bare "2e".
                if i < chars.count && (chars[i] == "e" || chars[i] == "E") {
                    var look = i + 1
                    var exponent = ""
                    if look < chars.count && (chars[look] == "+" || chars[look] == "-") {
                        let signIndex = look
                        look += 1
                        if look < chars.count && isASCIIDigit(chars[look]) {
                            exponent.append(chars[signIndex])
                        } else {
                            look = signIndex
                        }
                    }
                    if look < chars.count && isASCIIDigit(chars[look]) {
                        while look < chars.count && isASCIIDigit(chars[look]) {
                            exponent.append(chars[look])
                            look += 1
                        }
                        text.append("e")
                        text.append(exponent)
                        i = look
                    }
                }
                guard let value = Double(text), value.isFinite else { throw CalcError.invalidExpression }
                tokens.append(.number(value))
                continue
            }

            switch c {
            case "+": tokens.append(.plus)
            case "-", "−": tokens.append(.minus)
            case "*", "×": tokens.append(.times)
            case "/", "÷": tokens.append(.divide)
            case "^": tokens.append(.power)
            case "(": tokens.append(.leftParen)
            case ")": tokens.append(.rightParen)
            case "|": tokens.append(.pipe)
            case "!": tokens.append(.factorial)
            case "²": tokens.append(.square)
            case "³": tokens.append(.cube)
            case "%": tokens.append(.percent)
            case "⁻":
                if i + 1 < chars.count && chars[i + 1] == "¹" {
                    tokens.append(.inverse)
                    i += 1
                } else {
                    throw CalcError.invalidExpression
                }
            case "√": tokens.append(.ident("sqrt"))
            case "∛": tokens.append(.ident("cbrt"))
            case "π": tokens.append(.ident("pi"))
            default:
                if c.isLetter {
                    var name = ""
                    while i < chars.count && (chars[i].isLetter || isASCIIDigit(chars[i])) {
                        name.append(chars[i])
                        i += 1
                    }
                    tokens.append(.ident(name.lowercased()))
                    continue
                }
                throw CalcError.invalidExpression
            }
            i += 1
        }
        return tokens
    }

    // MARK: - Recursive descent parser

    private final class Parser {
        private let tokens: [Token]
        private let angleMode: AngleMode
        private var pos = 0
        private var pipeDepth = 0

        init(tokens: [Token], angleMode: AngleMode) {
            self.tokens = tokens
            self.angleMode = angleMode
        }

        private var current: Token? {
            pos < tokens.count ? tokens[pos] : nil
        }

        @discardableResult
        private func advance() -> Token? {
            let token = current
            if pos < tokens.count { pos += 1 }
            return token
        }

        private func match(_ token: Token) -> Bool {
            guard current == token else { return false }
            pos += 1
            return true
        }

        private func startsPrimary(_ token: Token?) -> Bool {
            guard let token else { return false }
            switch token {
            case .number, .ident, .leftParen: return true
            case .pipe: return pipeDepth == 0
            default: return false
            }
        }

        func parse() throws -> Double {
            guard !tokens.isEmpty else { throw CalcError.invalidExpression }
            let value = try parseExpression()
            guard pos == tokens.count else { throw CalcError.invalidExpression }
            return try MathFunctions.finite(value)
        }

        // expression := term (('+' | '-') term)*
        private func parseExpression() throws -> Double {
            var value = try parseTerm()
            while true {
                switch current {
                case .plus:
                    advance()
                    value = try MathFunctions.finite(value + parseTerm())
                case .minus:
                    advance()
                    value = try MathFunctions.finite(value - parseTerm())
                default:
                    return value
                }
            }
        }

        // term := unary (('*' | '/') unary | implicit unary)*
        private func parseTerm() throws -> Double {
            var value = try parseUnary()
            while true {
                if match(.times) {
                    value = try MathFunctions.finite(value * parseUnary())
                } else if match(.divide) {
                    let rhs = try parseUnary()
                    guard rhs != 0 else { throw CalcError.divisionByZero }
                    value = try MathFunctions.finite(value / rhs)
                } else if startsPrimary(current) {
                    value = try MathFunctions.finite(value * parseUnary())
                } else {
                    return value
                }
            }
        }

        // unary := ('+' | '-') unary | power
        private func parseUnary() throws -> Double {
            if match(.plus) { return try parseUnary() }
            if match(.minus) { return try MathFunctions.finite(-parseUnary()) }
            return try parsePower()
        }

        // power := postfix ('^' unary)?  (right-associative)
        private func parsePower() throws -> Double {
            let base = try parsePostfix()
            if match(.power) {
                let exponent = try parseUnary()
                return try MathFunctions.power(base, exponent)
            }
            return base
        }

        // postfix := primary ('!' | '²' | '³' | '⁻¹' | '%')*
        private func parsePostfix() throws -> Double {
            var value = try parsePrimary()
            while true {
                switch current {
                case .factorial:
                    advance()
                    value = try MathFunctions.factorial(value)
                case .square:
                    advance()
                    value = try MathFunctions.finite(value * value)
                case .cube:
                    advance()
                    value = try MathFunctions.finite(value * value * value)
                case .inverse:
                    advance()
                    guard value != 0 else { throw CalcError.divisionByZero }
                    value = try MathFunctions.finite(1.0 / value)
                case .percent:
                    advance()
                    value = try MathFunctions.finite(value / 100.0)
                default:
                    return value
                }
            }
        }

        private func parsePrimary() throws -> Double {
            guard let token = current else { throw CalcError.invalidExpression }
            advance()

            switch token {
            case .number(let value):
                return try MathFunctions.finite(value)

            case .leftParen:
                let value = try parseExpression()
                // A missing closing parenthesis is auto-closed on evaluation.
                if current == .rightParen { advance() }
                return value

            case .pipe:
                pipeDepth += 1
                let value = try parseExpression()
                if current == .pipe {
                    advance()
                    pipeDepth -= 1
                }
                return try MathFunctions.finite(abs(value))

            case .ident(let name):
                switch name {
                case "pi", "π": return .pi
                case "e": return .e
                default: break
                }
                guard let function = FunctionName(rawValue: name) else {
                    throw CalcError.invalidExpression
                }
                let argument: Double
                if current == .leftParen {
                    advance()
                    argument = try parseExpression()
                    if current == .rightParen { advance() }
                } else {
                    argument = try parseUnary()
                }
                return try apply(function, argument)

            default:
                throw CalcError.invalidExpression
            }
        }

        private func apply(_ function: FunctionName, _ x: Double) throws -> Double {
            switch function {
            case .sin: return try MathFunctions.sin(x, mode: angleMode)
            case .cos: return try MathFunctions.cos(x, mode: angleMode)
            case .tan: return try MathFunctions.tan(x, mode: angleMode)
            case .asin: return try MathFunctions.asin(x, mode: angleMode)
            case .acos: return try MathFunctions.acos(x, mode: angleMode)
            case .atan: return try MathFunctions.atan(x, mode: angleMode)
            case .sinh: return try MathFunctions.sinh(x)
            case .cosh: return try MathFunctions.cosh(x)
            case .tanh: return try MathFunctions.tanh(x)
            case .sqrt: return try MathFunctions.sqrt(x)
            case .cbrt: return try MathFunctions.cbrt(x)
            case .log: return try MathFunctions.log10(x)
            case .ln: return try MathFunctions.ln(x)
            case .log2: return try MathFunctions.log2(x)
            case .abs: return try MathFunctions.finite(abs(x))
            case .exp: return try MathFunctions.finite(Darwin.exp(x))
            case .sqr: return try MathFunctions.finite(x * x)
            case .cube: return try MathFunctions.finite(x * x * x)
            case .inv:
                guard x != 0 else { throw CalcError.divisionByZero }
                return try MathFunctions.finite(1.0 / x)
            case .fact: return try MathFunctions.factorial(x)
            case .pow10: return try MathFunctions.power(10, x)
            case .pow2: return try MathFunctions.power(2, x)
            }
        }
    }

    private enum FunctionName: String {
        case sin, cos, tan, asin, acos, atan
        case sinh, cosh, tanh
        case sqrt, cbrt
        case log, ln, log2
        case abs, exp, sqr, cube, inv, fact, pow10, pow2
    }
}
