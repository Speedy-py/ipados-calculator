import XCTest
@testable import CalculatorApp

final class ScientificEvaluatorTests: XCTestCase {

    func testBasicArithmeticAndPrecedence() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("2+3*4"), 14)
        XCTAssertEqual(try ScientificEvaluator.evaluate("(2+3)*4"), 20)
        XCTAssertEqual(try ScientificEvaluator.evaluate("100/4/5"), 5)
        XCTAssertEqual(try ScientificEvaluator.evaluate("10-3-2"), 5)
        XCTAssertEqual(try ScientificEvaluator.evaluate("-3+5"), 2)
        XCTAssertEqual(try ScientificEvaluator.evaluate("-(2+3)^2"), -25)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2^3^2"), 512, accuracy: 1e-9)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2^-3"), 0.125)
    }

    func testImplicitMultiplication() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("2(3+4)"), 14)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2π"), 2 * Double.pi, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("(1+2)(3+4)"), 21)
        XCTAssertEqual(try ScientificEvaluator.evaluate("3sin(30)"), 1.5, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2*-3"), -6)
    }

    func testScientificNotationLiterals() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("1.5e+2"), 150)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2e-3"), 0.002)
        XCTAssertEqual(try ScientificEvaluator.evaluate("1e3*2e2"), 200000)
    }

    func testTrigonometryDegreesAndRadians() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("sin(30)", angleMode: .degrees), 0.5, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("cos(60)", angleMode: .degrees), 0.5, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("tan(45)", angleMode: .degrees), 1.0, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("sin(π/2)", angleMode: .radians), 1.0, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("asin(0.5)", angleMode: .degrees), 30, accuracy: 1e-10)
        XCTAssertEqual(try ScientificEvaluator.evaluate("acos(0.5)", angleMode: .degrees), 60, accuracy: 1e-10)
        XCTAssertEqual(try ScientificEvaluator.evaluate("atan(1)", angleMode: .degrees), 45, accuracy: 1e-10)
        XCTAssertEqual(try ScientificEvaluator.evaluate("asin(1)", angleMode: .radians), Double.pi / 2, accuracy: 1e-12)
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("tan(90)", angleMode: .degrees))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("asin(2)"))
    }

    func testHyperbolicFunctions() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("sinh(0)"), 0)
        XCTAssertEqual(try ScientificEvaluator.evaluate("cosh(0)"), 1)
        XCTAssertEqual(try ScientificEvaluator.evaluate("tanh(0)"), 0)
        XCTAssertEqual(try ScientificEvaluator.evaluate("sinh(1)"), Foundation.sinh(1), accuracy: 1e-12)
    }

    func testLogarithmsRootsAndPowers() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("log(100)"), 2, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("ln(e)"), 1, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("log2(8)"), 3, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("√(9)"), 3, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("∛(27)"), 3, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("∛(-8)"), -2, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("5²"), 25)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2³"), 8)
        XCTAssertEqual(try ScientificEvaluator.evaluate("4⁻¹"), 0.25)
        XCTAssertEqual(try ScientificEvaluator.evaluate("2^10"), 1024, accuracy: 1e-12)
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("√(-1)"))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("ln(0)"))
    }

    func testFactorialAndAbsoluteValue() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("0!"), 1)
        XCTAssertEqual(try ScientificEvaluator.evaluate("5!"), 120)
        XCTAssertEqual(try ScientificEvaluator.evaluate("3!+4!"), 30)
        XCTAssertEqual(try ScientificEvaluator.evaluate("|-5+2|"), 3)
        XCTAssertEqual(try ScientificEvaluator.evaluate("170!") / 1e306, 7.2574156153, accuracy: 1e-6)
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("171!"))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("(-1)!"))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("2.5!"))
    }

    func testPercentBehavior() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("200+10%"), 220, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("200-10%"), 180, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("200*10%"), 20, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("200/10%"), 2000, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("10%"), 0.1, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("1.5e+2%"), 1.5, accuracy: 1e-12)
    }

    func testAutoClosingParenthesesAndErrors() throws {
        XCTAssertEqual(try ScientificEvaluator.evaluate("sin(30"), 0.5, accuracy: 1e-12)
        XCTAssertEqual(try ScientificEvaluator.evaluate("(2+3"), 5)
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("1/0")) { error in
            XCTAssertEqual(error as? CalcError, .divisionByZero)
        }
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("2+"))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate(""))
        XCTAssertThrowsError(try ScientificEvaluator.evaluate("2??3"))
    }
}
