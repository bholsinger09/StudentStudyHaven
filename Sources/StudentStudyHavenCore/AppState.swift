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

    // Dependencies
    public let authRepository: AuthRepositoryProtocol
    public let userRepository: UserRepositoryProtocol
    public let classRepository: ClassRepositoryProtocol
    public let assignmentRepository: AssignmentRepositoryProtocol
    public let flashcardRepository: FlashcardRepositoryProtocol
    public let noteRepository: NoteRepositoryProtocol
    public let studyGroupRepository: StudyGroupRepositoryProtocol
    public let studySessionRepository: GroupStudySessionRepositoryProtocol
    public let groupMessageRepository: GroupMessageRepositoryProtocol

    public init() {
        print("🎯 AppState.init() - Application initializing...")
        
        // Initialize with Firebase repositories for Study Groups, mocks for others
        let container = DependencyContainer.shared
        self.authRepository = container.authRepository
        self.userRepository = container.userRepository
        self.classRepository = container.classRepository
        self.assignmentRepository = container.assignmentRepository
        self.flashcardRepository = container.flashcardRepository
        self.noteRepository = container.noteRepository
        self.studyGroupRepository = container.studyGroupRepository
        self.studySessionRepository = container.studySessionRepository
        self.groupMessageRepository = container.groupMessageRepository
        
        print("🎯 AppState: All repositories initialized")

        Task {
            // Initialize CloudKit for iCloud integration
            print("🎯 AppState: Starting CloudKit initialization task...")
            do {
                print("🎯 AppState: Calling CloudKitManager.shared.initialize()...")
                try await CloudKitManager.shared.initialize()
                print("✅ AppState: CloudKit initialized successfully!")
            } catch {
                print("❌ AppState: CloudKit initialization failed: \(error)")
                let nsError = error as NSError
                print("   Domain: \(nsError.domain)")
                print("   Code: \(nsError.code)")
            }
            
            print("🎯 AppState: Checking authentication status...")
            await checkAuthStatus()
        }
    }

    func checkAuthStatus() async {
        if let session = await authRepository.getCurrentSession() {
            currentUser = session.user
            isAuthenticated = true
        }
    }

    public func login(user: User) {
        print("🔐 AppState.login() - User logging in: \(user.id)")
        currentUser = user
        isAuthenticated = true
        // Notify ErrorMonitor that user is logged in
        Task {
            print("🔐 AppState.login() - Notifying ErrorMonitor of login")
            await ErrorMonitor.shared.setUserLoggedIn(true)
        }
    }

    public func logout() async {
        print("🔓 AppState.logout() - User logging out")
        try? await authRepository.logout()
        if let user = currentUser { await AssignmentAlerts.reconcile(user: user.id, active: []) }
        GoalSnapshot.publish(minutes: 0, goal: 0)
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
