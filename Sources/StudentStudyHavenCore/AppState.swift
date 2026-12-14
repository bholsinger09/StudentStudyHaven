import Authentication
import ClassManagement
import Core
import Flashcards
import iCloudIntegration
import Notes
import StudyGroups
import SwiftUI

/// Application state management
@MainActor
public class AppState: ObservableObject {
    @Published public var currentUser: User?
    @Published public var isAuthenticated: Bool = false

    private var data = DependencyContainer.shared
    var isDemo: Bool { currentUser?.id == MockAuthRepositoryImpl.demoUserID }
    var studyMaterialClassID: String { isDemo ? "sample-biology" : currentUser?.collegeId ?? "" }

    public var authRepository: AuthRepositoryProtocol { DependencyContainer.shared.authRepository }
    public var userRepository: UserRepositoryProtocol { data.userRepository }
    public var classRepository: ClassRepositoryProtocol { data.classRepository }
    public var assignmentRepository: AssignmentRepositoryProtocol { data.assignmentRepository }
    public var flashcardRepository: FlashcardRepositoryProtocol { data.flashcardRepository }
    public var noteRepository: NoteRepositoryProtocol { data.noteRepository }
    public var studyGroupRepository: StudyGroupRepositoryProtocol { data.studyGroupRepository }
    public var studySessionRepository: GroupStudySessionRepositoryProtocol { data.studySessionRepository }
    public var groupMessageRepository: GroupMessageRepositoryProtocol { data.groupMessageRepository }

    public init() {
        Task { await checkAuthStatus() }
    }

    func checkAuthStatus() async {
        if let session = await authRepository.getCurrentSession(), currentUser == nil {
            login(user: session.user)
        }
    }

    public func login(user: User) {
        let demo = user.id == MockAuthRepositoryImpl.demoUserID
        data = demo ? DependencyContainer(sampleUser: user) : .shared
        currentUser = user
        isAuthenticated = true
        guard !demo else { return }
        Task {
            await ErrorMonitor.shared.setUserLoggedIn(true)
            do {
                try await CloudKitManager.shared.initialize()
            } catch {
                print("CloudKit initialization failed (code \((error as NSError).code))")
            }
        }
    }

    public func logout() async {
        print("🔓 AppState.logout() - User logging out")
        try? await authRepository.logout()
        if let user = currentUser { await AssignmentAlerts.reconcile(user: user.id, active: []) }
        GoalSnapshot.publish(minutes: 0, goal: 0)
        data = .shared
        currentUser = nil
        isAuthenticated = false
        // Notify ErrorMonitor that user is logged out
        Task {
            print("🔓 AppState.logout() - Notifying ErrorMonitor of logout")
            await ErrorMonitor.shared.setUserLoggedIn(false)
        }
    }

    public func updateUserCollege(collegeId: String) {
        print("🏫 AppState.updateUserCollege() - Updating user college to: \(collegeId)")
        if var user = currentUser {
            user.collegeId = collegeId
            currentUser = user
            print("✅ AppState: User college updated to \(collegeId)")
        }
    }
}
