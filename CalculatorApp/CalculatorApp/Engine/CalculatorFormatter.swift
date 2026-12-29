import Foundation

/// Formatting helpers shared by the engine, display and history.
/// Uses a fixed en_US_POSIX locale so calculations never depend on device locale.
enum CalculatorFormatter {

    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    private static func isASCIIDigit(_ c: Character) -> Bool {
        guard c.unicodeScalars.count == 1, let scalar = c.unicodeScalars.first else { return false }
        return scalar.value >= 48 && scalar.value <= 57
    }

    // MARK: - Display formatting

    /// Formats a result for the main display (grouping separators, automatic precision).
    static func format(_ value: Double, significantDigits: Int = 10) -> String {
        guard value.isFinite else { return "Error" }
        if value == 0 { return "0" }

        let magnitude = abs(value)
        if magnitude >= 1e12 || magnitude < 1e-7 {
            return scientific(value, digits: 9)
        }

        let integerDigits = max(1, Int(floor(log10(magnitude))) + 1)
        let fractionDigits = max(0, min(9, significantDigits - integerDigits))

        let formatter = NumberFormatter()
        formatter.locale = posixLocale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        formatter.decimalSeparator = "."
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = fractionDigits
        formatter.roundingMode = .halfUp

        let text = formatter.string(from: NSNumber(value: value)) ?? "\(value)"
        return text == "-0" ? "0" : text
    }

    /// Formats a raw numeric literal used inside expressions (no grouping separators).
    static func raw(_ value: Double) -> String {
        guard value.isFinite else { return "0" }
        if value == 0 { return "0" }

        let magnitude = abs(value)
        if magnitude >= 1e12 || magnitude < 1e-7 {
            return scientific(value, digits: 9)
        }

        let integerDigits = max(1, Int(floor(log10(magnitude))) + 1)
        let fractionDigits = max(0, min(10, 12 - integerDigits))

        let formatter = NumberFormatter()
        formatter.locale = posixLocale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.decimalSeparator = "."
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = fractionDigits
        formatter.roundingMode = .halfUp

        let text = formatter.string(from: NSNumber(value: value)) ?? "\(value)"
        return text == "-0" ? "0" : text
    }

    static func scientific(_ value: Double, digits: Int = 9) -> String {
        guard value.isFinite, value != 0 else { return "0" }
        let exponent = Int(floor(log10(abs(value))))
        let mantissa = value / pow(10.0, Double(exponent))
        var text = String(format: "%.*f", digits, mantissa)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return "\(text)e\(exponent >= 0 ? "+" : "")\(exponent)"
    }

    /// Formats a number currently being typed (e.g. "38670" -> "38,670", "0." -> "0.").
    static func formatEntry(_ entry: String) -> String {
        guard !entry.isEmpty else { return "0" }
        let sign = entry.hasPrefix("-") ? "−" : ""
        let unsigned = entry.hasPrefix("-") ? String(entry.dropFirst()) : entry

        if let eIndex = unsigned.firstIndex(where: { $0 == "e" || $0 == "E" }) {
            let mantissa = String(unsigned[..<eIndex])
            let exponent = String(unsigned[eIndex...])
            return sign + groupIntegerPart(mantissa) + exponent
        }
        return sign + groupIntegerPart(unsigned)
    }

    private static func groupIntegerPart(_ text: String) -> String {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        let integer = String(parts.first ?? "")
        let grouped = addGroupingSeparators(integer)
        if parts.count > 1 {
            return grouped + "." + parts[1]
        }
        return grouped
    }

    private static func addGroupingSeparators(_ digits: String) -> String {
        guard digits.count > 3 else { return digits }
        var result = ""
        for (index, character) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 {
                result.append(",")
            }
            result.append(character)
        }
        return result
    }

    // MARK: - Expression presentation

    private static let functionDisplayNames: [String: String] = [
        "sqrt": "√",
        "cbrt": "∛",
        "asin": "sin⁻¹",
        "acos": "cos⁻¹",
        "atan": "tan⁻¹",
        "log2": "log₂",
        "pow10": "10^",
        "pow2": "2^",
        "inv": "1/"
    ]

    /// Converts a canonical internal expression into Apple's display typography.
    static func prettify(_ expression: String) -> String {
        let chars = Array(expression)
        var output = ""
        var i = 0

        while i < chars.count {
            let c = chars[i]
            if isASCIIDigit(c) || c == "." {
                var literal = ""
                while i < chars.count && (isASCIIDigit(chars[i]) || chars[i] == ".") {
                    literal.append(chars[i])
                    i += 1
                }
                if i < chars.count && (chars[i] == "e" || chars[i] == "E") {
                    var look = i + 1
                    if look < chars.count && (chars[look] == "+" || chars[look] == "-") {
                        look += 1
                    }
                    if look < chars.count && isASCIIDigit(chars[look]) {
                        literal.append(chars[i])
                        i += 1
                        if i < chars.count && (chars[i] == "+" || chars[i] == "-") {
                            literal.append(chars[i])
                            i += 1
                        }
                        while i < chars.count && isASCIIDigit(chars[i]) {
                            literal.append(chars[i])
                            i += 1
                        }
                    }
                }
                output += groupLiteral(literal)
                continue
            }

            if c.isLetter {
                var word = ""
                while i < chars.count && (chars[i].isLetter || isASCIIDigit(chars[i])) {
                    word.append(chars[i])
                    i += 1
                }
                if word == "pi" {
                    output += "π"
                } else if let display = functionDisplayNames[word] {
                    output += display
                } else {
                    output += word
                }
                continue
            }

            switch c {
            case "*": output += "×"
            case "/": output += "÷"
            case "-": output += "−"
            default: output.append(c)
            }
            i += 1
        }
        return output
    }

    private static func groupLiteral(_ literal: String) -> String {
        guard let eIndex = literal.firstIndex(where: { $0 == "e" || $0 == "E" }) else {
            return groupIntegerPart(literal)
        }
        return groupIntegerPart(String(literal[..<eIndex])) + String(literal[eIndex...])
    }
}
