import XCTest
@testable import CalculatorApp

final class FormatterTests: XCTestCase {

    func testDisplayFormatting() {
        XCTAssertEqual(CalculatorFormatter.format(0), "0")
        XCTAssertEqual(CalculatorFormatter.format(0.7734), "0.7734")
        XCTAssertEqual(CalculatorFormatter.format(38670), "38,670")
        XCTAssertEqual(CalculatorFormatter.format(1234567.89), "1,234,567.89")
        XCTAssertEqual(CalculatorFormatter.format(2.0 / 3.0), "0.666666667")
        XCTAssertEqual(CalculatorFormatter.format(0.1 + 0.2), "0.3")
        XCTAssertEqual(CalculatorFormatter.format(-0.0), "0")
        XCTAssertEqual(CalculatorFormatter.format(Double.infinity), "Error")
        XCTAssertTrue(CalculatorFormatter.format(1e15).contains("e+15"))
        XCTAssertTrue(CalculatorFormatter.format(1e-9).contains("e-9"))
    }

    func testRawAndEntryFormatting() {
        XCTAssertEqual(CalculatorFormatter.raw(38670), "38670")
        XCTAssertEqual(CalculatorFormatter.raw(0.1 + 0.2), "0.3")
        XCTAssertEqual(CalculatorFormatter.formatEntry("38670"), "38,670")
        XCTAssertEqual(CalculatorFormatter.formatEntry("-1234.5"), "−1,234.5")
        XCTAssertEqual(CalculatorFormatter.formatEntry("0."), "0.")
        XCTAssertEqual(CalculatorFormatter.formatEntry("-0"), "−0")
    }

    func testExpressionPrettifying() {
        XCTAssertEqual(CalculatorFormatter.prettify("38670/50000"), "38,670÷50,000")
        XCTAssertEqual(CalculatorFormatter.prettify("2*3-4+5"), "2×3−4+5")
        XCTAssertEqual(CalculatorFormatter.prettify("sin(30)+√(9)"), "sin(30)+√(9)")
        XCTAssertEqual(CalculatorFormatter.prettify("2π+asin(0.5)"), "2π+sin⁻¹(0.5)")
        XCTAssertEqual(CalculatorFormatter.prettify("log2(8)"), "log₂(8)")
    }
}
