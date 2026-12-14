import XCTest
@testable import Core

final class RecentWritesTests: XCTestCase {
    func testDelayedQueryAndDeletion() async {
        let recent = RecentWrites<Class>()
        let now = Date()
        let biology = Class(userId: "student", name: "Biology", courseCode: "BIO101")
        await recent.saved(biology, now: now)
        let missing = await recent.merging([], now: now) { $0.userId == "student" }
        XCTAssertEqual(missing, [biology])
        let other = await recent.merging([], now: now) { $0.userId == "other" }
        XCTAssertTrue(other.isEmpty)
        let indexed = await recent.merging([biology], now: now) { _ in true }
        XCTAssertEqual(indexed, [biology])
        let expired = await recent.merging([], now: now.addingTimeInterval(91)) { _ in true }
        XCTAssertTrue(expired.isEmpty)
        await recent.saved(biology)
        await recent.deleted(biology.id)
        let deleted = await recent.merging([biology]) { _ in true }
        XCTAssertTrue(deleted.isEmpty)
    }
}
