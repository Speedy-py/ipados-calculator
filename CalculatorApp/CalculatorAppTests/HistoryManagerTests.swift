import XCTest
@testable import CalculatorApp

final class HistoryManagerTests: XCTestCase {

    private var tempURL: URL!

    override func setUp() {
        super.setUp()
        tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("calculator-history-\(UUID().uuidString).json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempURL)
        super.tearDown()
    }

    func testAddDeleteAndPersistence() {
        let manager = HistoryManager(fileURL: tempURL)
        XCTAssertTrue(manager.entries.isEmpty)

        let first = HistoryEntry(expression: "38,670÷50,000", result: "0.7734", value: 0.7734)
        let second = HistoryEntry(expression: "2+2", result: "4", value: 4)
        manager.add(first)
        manager.add(second)
        XCTAssertEqual(manager.entries.count, 2)
        XCTAssertEqual(manager.entries.first?.expression, "2+2")

        // Wait briefly for the async atomic write to finish.
        let predicate = NSPredicate { _, _ in FileManager.default.fileExists(atPath: self.tempURL.path) }
        expectation(for: predicate, evaluatedWith: NSNull())
        waitForExpectations(timeout: 2)

        let reloaded = HistoryManager(fileURL: tempURL)
        XCTAssertEqual(reloaded.entries.count, 2)
        XCTAssertEqual(reloaded.entries.first?.expression, "2+2")

        reloaded.delete(first)
        XCTAssertEqual(reloaded.entries.count, 1)
        XCTAssertEqual(reloaded.entries.first?.expression, "2+2")

        reloaded.clear()
        XCTAssertTrue(reloaded.entries.isEmpty)
    }

    func testEntryLimitKeepsMemoryBounded() {
        let manager = HistoryManager(fileURL: tempURL)
        for i in 0..<300 {
            manager.add(HistoryEntry(expression: "\(i)+1", result: "\(i + 1)", value: Double(i + 1)))
        }
        XCTAssertEqual(manager.entries.count, 250)
        XCTAssertEqual(manager.entries.first?.expression, "299+1")
    }
}
