import CloudKit
import Core
import XCTest
@testable import StudyGroups

final class GroupRecordDateTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testSessionDates() {
        let session = GroupStudySession(studyGroupId: "g", title: "Review", scheduledAt: start,
            createdBy: "u", attendeeIds: ["u"], createdAt: start.addingTimeInterval(-120),
            updatedAt: start.addingTimeInterval(-60))
        let record = session.toCKRecord()
        XCTAssertEqual(record["studeyGroupId"] as? String, "g")
        XCTAssertNil(record["studyGroupId"])
        XCTAssertEqual(record["scheduledAt"] as? Date, session.scheduledAt)
        XCTAssertEqual(record["createdAt"] as? Date, session.createdAt)
        XCTAssertEqual(record["updatedAt"] as? Date, session.updatedAt)
        XCTAssertEqual(GroupStudySession.fromCKRecord(record), session)
    }

    func testMessageDates() {
        var message = GroupMessage(studyGroupId: "g", senderId: "u", senderName: "Student",
                                   content: "Review", timestamp: start)
        let original = message.toCKRecord()
        XCTAssertNil(original["editedAt"])
        XCTAssertEqual(original["timestamp"] as? Date, start)
        XCTAssertEqual(GroupMessage.fromCKRecord(original), message)
        message.isEdited = true
        message.editedAt = start.addingTimeInterval(60)
        let edited = message.toCKRecord()
        XCTAssertEqual(edited["editedAt"] as? Date, message.editedAt)
        XCTAssertEqual(GroupMessage.fromCKRecord(edited), message)
    }
}
