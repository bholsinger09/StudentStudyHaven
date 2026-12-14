import Authentication
import Core
import StudentStudyHavenCore
import XCTest

final class ReviewAccessTests: XCTestCase {
    @MainActor
    func testDemoLoginAndIsolation() async throws {
        let app = AppState()
        let env = ProcessInfo.processInfo.environment
        guard let email = env["REVIEW_EMAIL"], let password = env["REVIEW_PASSWORD"] else {
            throw XCTSkip("Supply the local review login to exercise the sign-in path.")
        }
        let login = LoginUseCase(authRepository: app.authRepository)
        let credentials = LoginCredentials(email: email, password: password)
        let session = try await login.execute(credentials: credentials)
        guard session.user.id == MockAuthRepositoryImpl.demoUserID else {
            return XCTFail("Expected sample account")
        }
        app.login(user: session.user)
        XCTAssertTrue(app.isAuthenticated)
        let courses = try await app.classRepository.getClasses(for: session.user.id)
        let biology = try XCTUnwrap(courses.first)
        let work = try await app.assignmentRepository.getAssignments(for: biology.id)
        XCTAssertEqual(work.count, 2)
        let cards = try await app.flashcardRepository.getFlashcards(for: biology.id)
        let notes = try await app.noteRepository.getNotes(for: biology.id)
        let groups = try await app.studyGroupRepository.getStudyGroups(for: session.user.id)
        XCTAssertFalse(groups.isEmpty)
        XCTAssertEqual(cards.first?.noteIds.first, try XCTUnwrap(notes.first).id)
        _ = try await app.assignmentRepository.createAssignment(
            Assignment(classId: biology.id, name: "Temporary", dueDate: Date(), weight: 10))
        let edited = try await app.assignmentRepository.getAssignments(for: biology.id)
        XCTAssertEqual(edited.count, 3)
        try await app.authRepository.logout()
        let next = try await login.execute(credentials: credentials)
        app.login(user: next.user)
        let reset = try await app.assignmentRepository.getAssignments(for: biology.id)
        XCTAssertEqual(reset.count, 2)
    }
}
