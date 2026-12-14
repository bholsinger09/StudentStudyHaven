import Authentication
import ClassManagement
import Core
import Flashcards
import GradeTracking
import iCloudIntegration
import Notes
import StudyGroups
import Foundation

/// Dependency injection container for managing repository instances
/// Provides a central place to configure and access repositories throughout the app
@MainActor
public class DependencyContainer {
    public static let shared = DependencyContainer()
    
    // MARK: - Configuration
    
    /// Set to true to use mock repositories for testing/development
    /// Set to false to use Firebase repositories for production
    public var useMockRepositories: Bool = false
    
    // MARK: - Repository Instances
    
    // Assignment repository (uses CloudKit via iCloudIntegration)
    public lazy var assignmentRepository: AssignmentRepositoryProtocol = {
        if useMockRepositories {
            return MockAssignmentRepository()
        } else {
            return CloudKitAssignmentRepositoryImpl()
        }
    }()
    
    public lazy var authRepository: AuthRepositoryProtocol = {
        if useMockRepositories {
            return MockAuthRepositoryImpl()
        } else {
            return MockAuthRepositoryImpl() // FirebaseAuthRepositoryImpl() when ready
        }
    }()
    
    public lazy var userRepository: UserRepositoryProtocol = {
        return MockUserRepositoryImpl()
    }()
    
    public lazy var classRepository: ClassRepositoryProtocol = {
        if useMockRepositories {
            return MockClassRepositoryImpl()
        } else {
            return CloudKitClassRepositoryImpl()
        }
    }()
    
    public lazy var flashcardRepository: FlashcardRepositoryProtocol = {
        if useMockRepositories {
            return MockFlashcardRepositoryImpl()
        } else {
            return CloudKitFlashcardRepositoryImpl()
        }
    }()
    
    public lazy var noteRepository: NoteRepositoryProtocol = {
        if useMockRepositories {
            return MockNoteRepositoryImpl()
        } else {
            return CloudKitNoteRepositoryImpl()
        }
    }()
    
    public lazy var studyGroupRepository: StudyGroupRepositoryProtocol = {
        if useMockRepositories {
            return MockStudyGroupRepositoryImpl()
        } else {
            return CloudKitStudyGroupRepositoryImpl()
        }
    }()
    
    public lazy var studySessionRepository: GroupStudySessionRepositoryProtocol = {
        if useMockRepositories {
            return MockStudySessionRepositoryImpl()
        } else {
            return CloudKitStudySessionRepositoryImpl()
        }
    }()
    
    public lazy var groupMessageRepository: GroupMessageRepositoryProtocol = {
        if useMockRepositories {
            return MockGroupMessageRepositoryImpl()
        } else {
            return CloudKitGroupMessageRepositoryImpl()
        }
    }()
    
    // MARK: - Initialization
    
    private init() {}

    // Each demo session owns its repositories. Never change the shared container.
    init(sampleUser user: User) {
        useMockRepositories = true
        let biology = Class(id: "sample-biology", userId: user.id, name: "Biology", courseCode: "BIO101")
        classRepository = MockClassRepositoryImpl(samples: [biology])
        var paper = Assignment(classId: biology.id, name: "Cellular respiration report",
                               dueDate: Date().addingTimeInterval(172800), weight: 20, type: .project)
        var plan = WorkPlan()
        plan.status = .started
        plan.steps = [ProjectStep(title: "Choose sources"), ProjectStep(title: "Write the discussion")]
        plan.steps[0].done = true
        paper.plan = plan
        let quiz = Assignment(classId: biology.id, name: "Cell structure quiz",
                              dueDate: Date().addingTimeInterval(-86400), score: 90, weight: 10, type: .quiz)
        assignmentRepository = MockAssignmentRepository(samples: [paper, quiz])
        let note = Note(classId: biology.id, userId: user.id, title: "Cellular respiration",
                        content: "Glycolysis occurs in the cytoplasm. The citric acid cycle occurs in the mitochondrial matrix.",
                        tags: ["Biology"])
        noteRepository = MockNoteRepositoryImpl(samples: [note])
        flashcardRepository = MockFlashcardRepositoryImpl(samples: [
            Flashcard(classId: biology.id, userId: user.id, front: "Where does glycolysis occur?",
                      back: "In the cytoplasm.", noteIds: [note.id])
        ])
        studyGroupRepository = MockStudyGroupRepositoryImpl(samples: [
            StudyGroup(name: "Biology study circle", classId: biology.id, collegeId: user.collegeId ?? "",
                       createdBy: user.id, memberIds: [user.id])
        ])
    }
    
    /// Reset all repository instances (useful for testing or switching modes)
    public func reset() {
        if useMockRepositories {
            authRepository = MockAuthRepositoryImpl()
            userRepository = MockUserRepositoryImpl()
            classRepository = MockClassRepositoryImpl()
            flashcardRepository = MockFlashcardRepositoryImpl()
            noteRepository = MockNoteRepositoryImpl()
            studyGroupRepository = MockStudyGroupRepositoryImpl()
            studySessionRepository = MockStudySessionRepositoryImpl()
            groupMessageRepository = MockGroupMessageRepositoryImpl()
            assignmentRepository = MockAssignmentRepository()
        } else {
            authRepository = MockAuthRepositoryImpl()
            userRepository = MockUserRepositoryImpl()
            classRepository = CloudKitClassRepositoryImpl()
            flashcardRepository = CloudKitFlashcardRepositoryImpl()
            noteRepository = CloudKitNoteRepositoryImpl()
            studyGroupRepository = CloudKitStudyGroupRepositoryImpl()
            studySessionRepository = CloudKitStudySessionRepositoryImpl()
            groupMessageRepository = CloudKitGroupMessageRepositoryImpl()
            assignmentRepository = CloudKitAssignmentRepositoryImpl()
        }
    }
}
