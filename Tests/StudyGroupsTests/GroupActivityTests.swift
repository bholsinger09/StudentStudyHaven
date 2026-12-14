import Core
import XCTest
@testable import StudyGroups

final class GroupActivityTests: XCTestCase {
    func testMemberActivityAndGroupIsolation() async throws {
        let group = StudyGroup(name: "Biology", classId: "c", collegeId: "school",
                               createdBy: "student", memberIds: ["student"])
        let groups = MockStudyGroupRepositoryImpl(samples: [group])
        let messages = MockGroupMessageRepositoryImpl()
        let sessions = MockStudySessionRepositoryImpl()
        let send = SendGroupMessageUseCase(groupMessageRepository: messages, studyGroupRepository: groups)
        let saved = try await send.execute(studyGroupId: group.id, senderId: "student",
                                           senderName: "Student", content: "  Study tonight? ")
        XCTAssertEqual(saved.content, "Study tonight?")
        let results = try await messages.getMessages(for: group.id, limit: 100)
        XCTAssertEqual(results.map(\.id), [saved.id])
        let other = try await messages.getMessages(for: "other", limit: 100)
        XCTAssertTrue(other.isEmpty)
        do {
            _ = try await send.execute(studyGroupId: group.id, senderId: "outsider",
                                       senderName: "Other", content: "test")
            XCTFail("Nonmember message accepted")
        } catch AppError.unauthorized {}
        let schedule = ScheduleStudySessionUseCase(studySessionRepository: sessions, studyGroupRepository: groups)
        let meeting = try await schedule.execute(studyGroupId: group.id, title: "Review",
            description: nil, scheduledAt: Date().addingTimeInterval(3600), durationMinutes: 60,
            location: "Library", isVirtual: false, meetingLink: nil, createdBy: "student", maxAttendees: nil)
        let upcoming = try await sessions.getUpcomingSessions(for: "student")
        XCTAssertEqual(upcoming.map(\.id), [meeting.id])
        let unrelated = try await sessions.getStudySessions(for: "other")
        XCTAssertTrue(unrelated.isEmpty)
    }
}
