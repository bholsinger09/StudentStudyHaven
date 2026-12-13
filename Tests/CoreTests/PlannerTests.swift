import XCTest
@testable import Core

final class PlannerTests: XCTestCase {
    func testSubmittedWorkDoesNotLowerGrade() throws {
        var work = Assignment(id: "a", classId: "c", name: "Essay", dueDate: Date(), weight: 50)
        let legacy = try JSONEncoder().encode(work)
        XCTAssertNil(try JSONDecoder().decode(Assignment.self, from: legacy).plan)
        var plan = WorkPlan()
        plan.steps = [ProjectStep(title: "Draft")]
        plan.status = .completed
        work.plan = plan
        XCTAssertTrue(work.needsAction)
        work.plan?.status = .submitted
        XCTAssertTrue(work.isSubmitted)
        XCTAssertFalse(work.needsAction)
        let copy = try JSONDecoder().decode(Assignment.self, from: JSONEncoder().encode(work))
        XCTAssertEqual(copy, work)
        let quiz = Assignment(id: "b", classId: "c", name: "Quiz", dueDate: Date(), score: 90, weight: 50)
        let grade = CourseGradeInfo(classId: "c", assignments: [quiz, work])
        XCTAssertEqual(grade.currentGrade, 90)
        XCTAssertEqual(grade.requiredScoreForTarget(85), 80)
        work.plan?.status = .excused
        XCTAssertFalse(work.needsAction)
        XCTAssertNil(CourseGradeInfo(classId: "c", assignments: [quiz, work]).requiredScoreForTarget(85))
    }

    func testDelayedTickCreditsFocusOnceAndSkipsDoNotAddMinutes() {
        let timer = StudySessionManager()
        var minutes = 0
        timer.onFocusCompleted = { value, _ in minutes += value }
        timer.start()
        timer.timerTick(now: Date().addingTimeInterval(1800))
        timer.timerTick(now: Date().addingTimeInterval(1800))
        XCTAssertEqual(minutes, 25)
        timer.skip()
        timer.start()
        timer.skip()
        XCTAssertEqual(minutes, 25)
    }
}
