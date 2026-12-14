import XCTest
@testable import Core

final class AssignmentOrderTests: XCTestCase {
    func testClassSortOptions() {
        let now = Date()
        let first = Assignment(id: "1", classId: "c", name: "Quiz 10", dueDate: now,
                               weight: 10, type: .quiz, createdAt: now)
        let second = Assignment(id: "2", classId: "c", name: "Quiz 2", dueDate: now.addingTimeInterval(60),
                                score: 80, weight: 10, type: .exam, createdAt: now.addingTimeInterval(10))
        XCTAssertEqual(AssignmentOrder.earliest.sorted([second, first]), [first, second])
        for order in [AssignmentOrder.latest, .newest, .name, .status, .type] {
            XCTAssertEqual(order.sorted([first, second]), [second, first], order.rawValue)
        }
    }
}
