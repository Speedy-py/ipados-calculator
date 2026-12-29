import Foundation
import Darwin

/// Pure mathematical helpers used by `ScientificEvaluator`.
/// Keeps angle conversion, domains and overflow checks in one place.
enum MathFunctions {

    // MARK: - Angle conversion

    static func toRadians(_ value: Double, mode: AngleMode) -> Double {
        mode == .degrees ? value * .pi / 180.0 : value
    }

    static func fromRadians(_ value: Double, mode: AngleMode) -> Double {
        mode == .degrees ? value * 180.0 / .pi : value
    }

    // MARK: - Trigonometric

    static func sin(_ x: Double, mode: AngleMode) throws -> Double {
        try finite(Darwin.sin(toRadians(x, mode: mode)))
    }

    static func cos(_ x: Double, mode: AngleMode) throws -> Double {
        try finite(Darwin.cos(toRadians(x, mode: mode)))
    }

    static func tan(_ x: Double, mode: AngleMode) throws -> Double {
        if mode == .degrees {
            let remainder = x.truncatingRemainder(dividingBy: 180.0)
            if abs(remainder - 90.0) < 1e-12 { throw CalcError.mathError }
        }
        let value = Darwin.tan(toRadians(x, mode: mode))
        // Snap near-zero results from floating point noise.
        return try finite(abs(value) < 1e-15 ? 0 : value)
    }

    static func asin(_ x: Double, mode: AngleMode) throws -> Double {
        guard x >= -1.0 && x <= 1.0 else { throw CalcError.mathError }
        return try finite(fromRadians(Darwin.asin(x), mode: mode))
    }

    static func acos(_ x: Double, mode: AngleMode) throws -> Double {
        guard x >= -1.0 && x <= 1.0 else { throw CalcError.mathError }
        return try finite(fromRadians(Darwin.acos(x), mode: mode))
    }

    static func atan(_ x: Double, mode: AngleMode) throws -> Double {
        try finite(fromRadians(Darwin.atan(x), mode: mode))
    }

    // MARK: - Hyperbolic

    static func sinh(_ x: Double) throws -> Double { try finite(Darwin.sinh(x)) }
    static func cosh(_ x: Double) throws -> Double { try finite(Darwin.cosh(x)) }
    static func tanh(_ x: Double) throws -> Double { try finite(Darwin.tanh(x)) }

    // MARK: - Roots, logs, powers

    static func sqrt(_ x: Double) throws -> Double {
        guard x >= 0 else { throw CalcError.mathError }
        return try finite(Darwin.sqrt(x))
    }

    static func cbrt(_ x: Double) throws -> Double {
        try finite(Darwin.cbrt(x))
    }

    static func log10(_ x: Double) throws -> Double {
        guard x > 0 else { throw CalcError.mathError }
        return try finite(Darwin.log10(x))
    }

    static func ln(_ x: Double) throws -> Double {
        guard x > 0 else { throw CalcError.mathError }
        return try finite(Darwin.log(x))
    }

    static func log2(_ x: Double) throws -> Double {
        guard x > 0 else { throw CalcError.mathError }
        return try finite(Darwin.log2(x))
    }

    static func power(_ base: Double, _ exponent: Double) throws -> Double {
        if base == 0 && exponent < 0 { throw CalcError.divisionByZero }
        let result = Darwin.pow(base, exponent)
        // pow(-8, 1/3) is NaN in C; real odd roots of negatives are valid.
        if result.isNaN, base < 0, exponent.rounded() == exponent, abs(exponent) < 1e12 {
            let n = Int(exponent)
            if n < 0 { throw CalcError.mathError }
            var acc = 1.0
            for _ in 0..<abs(n) { acc *= base }
            return try finite(n < 0 ? 1.0 / acc : acc)
        }
        return try finite(result)
    }

    // MARK: - Factorial

    /// Factorial of non-negative integers 0...170. 171! exceeds Double.max.
    static func factorial(_ x: Double) throws -> Double {
        guard x >= 0, x <= 170, x.rounded() == x else { throw CalcError.mathError }
        let n = Int(x)
        if n < 2 { return 1 }
        var result = 1.0
        for i in 2...n {
            result *= Double(i)
            if !result.isFinite { throw CalcError.overflow }
        }
        return result
    }

    static func finite(_ x: Double) throws -> Double {
        guard x.isFinite else { throw CalcError.overflow }
        return x
    }
}
