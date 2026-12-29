import XCTest
@testable import CalculatorApp

final class CalculatorEngineTests: XCTestCase {

    private var engine: CalculatorEngine!
    private var history: [HistoryEntry]!

    override func setUp() {
        super.setUp()
        engine = CalculatorEngine()
        history = []
        engine.onCalculation = { [weak self] entry in self?.history.append(entry) }
    }

    private func type(_ text: String) {
        for char in text {
            switch char {
            case "0"..."9": engine.inputDigit(Int(String(char))!)
            case ".": engine.inputDecimal()
            default: XCTFail("Unexpected character: \(char)")
            }
        }
    }

    func testReferenceScreenshotCalculation() {
        type("38670")
        XCTAssertEqual(engine.display, "38,670")
        engine.inputOperator(.divide)
        XCTAssertEqual(engine.activeOperator, .divide)
        type("50000")
        XCTAssertEqual(engine.display, "50,000")
        XCTAssertNil(engine.activeOperator)
        engine.inputEquals()

        XCTAssertEqual(engine.display, "0.7734")
        XCTAssertEqual(engine.expression, "38,670÷50,000")
        XCTAssertEqual(engine.state, .evaluated)
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history.first?.expression, "38,670÷50,000")
        XCTAssertEqual(history.first?.result, "0.7734")
    }

    func testOrderOfOperationsAndChaining() {
        engine.inputDigit(2)
        engine.inputOperator(.add)
        engine.inputDigit(3)
        engine.inputOperator(.multiply)
        XCTAssertEqual(engine.display, "5") // running result
        engine.inputDigit(4)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "14")
        XCTAssertEqual(engine.expression, "2+3×4")

        engine.inputOperator(.subtract)
        engine.inputDigit(2)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "12")
        XCTAssertEqual(engine.expression, "14−2")
        XCTAssertEqual(history.count, 2)
    }

    func testRepeatedEquals() {
        type("2")
        engine.inputOperator(.add)
        type("3")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "5")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "8")
        XCTAssertEqual(engine.expression, "5+3")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "11")
    }

    func testOperatorSwitching() {
        type("5")
        engine.inputOperator(.add)
        engine.inputOperator(.multiply)
        XCTAssertEqual(engine.activeOperator, .multiply)
        XCTAssertEqual(engine.expression, "5×")
        type("4")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "20")
    }

    func testPercentModes() {
        type("200")
        engine.inputOperator(.add)
        type("10")
        engine.inputPercent()
        engine.inputEquals()
        XCTAssertEqual(engine.display, "220")

        engine.reset()
        type("200")
        engine.inputOperator(.subtract)
        type("10")
        engine.inputPercent()
        engine.inputEquals()
        XCTAssertEqual(engine.display, "180")

        engine.reset()
        type("200")
        engine.inputOperator(.multiply)
        type("10")
        engine.inputPercent()
        engine.inputEquals()
        XCTAssertEqual(engine.display, "20")

        engine.reset()
        type("50")
        engine.inputPercent()
        XCTAssertEqual(engine.display, "0.5")
    }

    func testClearAndBackspace() {
        XCTAssertTrue(engine.showsAC)
        type("42")
        XCTAssertFalse(engine.showsAC)
        engine.inputBackspace()
        XCTAssertEqual(engine.display, "4")
        engine.inputBackspace()
        XCTAssertEqual(engine.display, "0")
        XCTAssertTrue(engine.showsAC)

        type("7")
        engine.inputOperator(.add)
        type("3")
        engine.inputClear()
        XCTAssertEqual(engine.display, "7")
        XCTAssertEqual(engine.expression, "7+")
        engine.inputClear()
        XCTAssertEqual(engine.display, "0")
        XCTAssertTrue(engine.showsAC)
    }

    func testToggleSignAndDecimal() {
        engine.inputToggleSign()
        engine.inputDigit(5)
        XCTAssertEqual(engine.display, "−5")
        engine.inputDecimal()
        engine.inputDigit(2)
        XCTAssertEqual(engine.display, "−5.2")
        engine.inputToggleSign()
        XCTAssertEqual(engine.display, "5.2")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "5.2")
    }

    func testDivisionByZeroAndRecovery() {
        engine.inputDigit(8)
        engine.inputOperator(.divide)
        engine.inputDigit(0)
        engine.inputEquals()
        XCTAssertEqual(engine.state, .error)
        XCTAssertEqual(engine.display, "Error")
        XCTAssertEqual(engine.lastError, .divisionByZero)
        XCTAssertEqual(history.count, 0)

        engine.inputDigit(9)
        XCTAssertEqual(engine.state, .enteringNumber)
        XCTAssertEqual(engine.display, "9")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "9")
    }

    func testScientificFunctionsAndOrderOfOperations() {
        engine.inputScientific(.sin)
        type("30")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "0.5")

        engine.inputScientific(.angleModeToggle)
        XCTAssertEqual(engine.angleMode, .radians)
        engine.inputScientific(.cos)
        engine.inputScientific(.pi)
        engine.inputScientific(.rightParen)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "−1")
    }

    func testScientificPowersRootsFactorialAndMemory() {
        type("5")
        engine.inputScientific(.square)
        XCTAssertEqual(engine.display, "25")

        engine.inputScientific(.cbrt)
        type("27")
        engine.inputScientific(.rightParen)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "3")

        type("5")
        engine.inputScientific(.factorial)
        XCTAssertEqual(engine.display, "120")
        engine.inputScientific(.memoryAdd)
        XCTAssertEqual(engine.memory, 120)
        engine.inputScientific(.memorySubtract)
        XCTAssertEqual(engine.memory, 0)

        engine.inputScientific(.memoryAdd)
        engine.inputScientific(.memoryRecall)
        XCTAssertEqual(engine.display, "120")
        engine.inputScientific(.memoryClear)
        XCTAssertFalse(engine.hasMemory)
    }

    func testParenthesesAndScientificNotation() {
        engine.inputScientific(.leftParen)
        type("2")
        engine.inputOperator(.add)
        type("3")
        engine.inputScientific(.rightParen)
        engine.inputOperator(.multiply)
        type("4")
        engine.inputEquals()
        XCTAssertEqual(engine.display, "20")

        engine.reset()
        engine.inputDigit(1)
        engine.inputDecimal()
        engine.inputDigit(5)
        engine.inputScientific(.exp)
        engine.inputOperator(.subtract)
        engine.inputDigit(2)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "0.015")
    }

    func testReuseResult() {
        type("123")
        engine.inputEquals()
        engine.inputDigit(9)
        engine.reuseResult(42)
        XCTAssertEqual(engine.display, "42")
        engine.inputOperator(.add)
        engine.inputDigit(1)
        engine.inputEquals()
        XCTAssertEqual(engine.display, "43")
    }
}
