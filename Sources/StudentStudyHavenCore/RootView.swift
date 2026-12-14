import Authentication
import ClassManagement
import Core
import Flashcards
import GradeTracking
import Notes
import StudyGroups
import SwiftUI

/// Root view that handles authentication state
public struct RootView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showOnboarding = false

    public init() {
        print("📱 RootView.init() - Initializing root view")
    }

    public var body: some View {
        Group {
            if appState.isAuthenticated {
                MainTabView()
                    .safeAreaInset(edge: .top) {
                        if appState.isDemo {
                            HStack {
                                Text("Demo · Sample data resets on sign out")
                                Spacer()
                                Button("Sign Out") { Task { await appState.logout() } }
                            }
                            .font(.caption).padding(10).background(.regularMaterial)
                        }
                    }
                    .sheet(isPresented: $showOnboarding) {
                        OnboardingView()
                    }
                    .onAppear {
                        if !hasCompletedOnboarding {
                            showOnboarding = true
                        }
                    }
            } else {
                AuthenticationCoordinator()
            }
        }
    }
}

/// Authentication coordinator with landing page
struct AuthenticationCoordinator: View {
    @EnvironmentObject var appState: AppState
    @State private var authStep: AuthStep = .landing

    var body: some View {
        NavigationStack {
            Group {
                switch authStep {
                case .landing:
                    AuthenticationLandingView(authStep: $authStep)

                case .login:
                    LoginView(
                        viewModel: LoginViewModel(
                            loginUseCase: LoginUseCase(
                                authRepository: appState.authRepository
                            )
                        ),
                        backAction: { authStep = .landing },
                        registerAction: { authStep = .register }
                    )

                case .register:
                    RegisterView(
                        viewModel: RegisterViewModel(
                            registerUseCase: RegisterUseCase(
                                authRepository: appState.authRepository
                            )
                        ),
                        backAction: { authStep = .landing }
                    )

                case .appleSignIn:
                    LoginView(
                        viewModel: LoginViewModel(
                            loginUseCase: LoginUseCase(
                                authRepository: appState.authRepository
                            )
                        ),
                        backAction: { authStep = .landing },
                        registerAction: { authStep = .register }
                    )
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidLogin)) { notification in
            if let user = notification.object as? User {
                appState.login(user: user)
            }
        }
    }
}

/// Main tab view after authentication
struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            AcademicHome(userID: appState.currentUser?.id ?? "")
                .id(appState.currentUser?.id)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)

            ClassesTab()
                .tabItem {
                    Label("Classes", systemImage: "book.fill")
                }
                .tag(1)

            NotesTab()
                .tabItem {
                    Label("Classroom Notetaking", systemImage: "pencil.and.list.clipboard")
                }
                .tag(2)

            FlashcardsTab()
                .tabItem {
                    Label("Flashcards", systemImage: "rectangle.stack.fill")
                }
                .tag(3)

            GradesTab()
                .tabItem {
                    Label("Grades", systemImage: "chart.pie.fill")
                }
                .tag(4)
            
            StudyGroupsTab()
                .tabItem {
                    Label("Study Groups", systemImage: "person.3.fill")
                }
                .tag(5)

            ProfileTab()
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
                .tag(6)
        }
    }
}

/// Classes tab
struct ClassesTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            ClassManagement.ClassListView(
                viewModel: ClassListViewModel(
                    getClassesUseCase: GetClassesUseCase(classRepository: appState.classRepository),
                    deleteClassUseCase: DeleteClassUseCase(
                        classRepository: appState.classRepository),
                    getAssignmentsForClassUseCase: GetAssignmentsForClassUseCase(
                        assignmentRepository: appState.assignmentRepository),
                    userId: appState.currentUser?.id ?? UUID().uuidString
                ),
                createClassUseCase: CreateClassUseCase(classRepository: appState.classRepository),
                updateClassUseCase: UpdateClassUseCase(classRepository: appState.classRepository),
                assignmentRepository: appState.assignmentRepository,
                classRepository: appState.classRepository,
                userId: appState.currentUser?.id ?? UUID().uuidString
            )
        }
    }
}

/// Class list view
struct ClassListView: View {
    let userId: UUID
    @EnvironmentObject var appState: AppState
    @State private var classes: [Class] = []
    @State private var isLoading = false
    @State private var showingAddClass = false

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
            } else if classes.isEmpty {
                EmptyClassesView {
                    showingAddClass = true
                }
            } else {
                List {
                    ForEach(classes) { classItem in
                        NavigationLink(destination: ClassDetailView(
                            classItem: classItem, classRepository: appState.classRepository,
                            assignmentRepository: appState.assignmentRepository
                        )) {
                            ClassRow(classItem: classItem)
                        }
                    }
                    .onDelete { indexSet in
                        deleteClasses(at: indexSet)
                    }
                }
            }
        }
        .navigationTitle("My Classes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showingAddClass = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddClass) {
            AddClassView(
                viewModel: ClassFormViewModel(
                    createClassUseCase: CreateClassUseCase(
                        classRepository: appState.classRepository),
                    updateClassUseCase: UpdateClassUseCase(
                        classRepository: appState.classRepository),
                    userId: userId.uuidString
                ))
        }
        .task {
            await loadClasses()
        }
    }

    private func loadClasses() async {
        isLoading = true
        do {
            let useCase = GetClassesUseCase(classRepository: appState.classRepository)
            classes = try await useCase.execute(userId: userId.uuidString)
        } catch {
            print("Error loading classes: \(error)")
        }
        isLoading = false
    }

    private func deleteClasses(at offsets: IndexSet) {
        Task {
            let useCase = DeleteClassUseCase(classRepository: appState.classRepository)
            for index in offsets {
                do {
                    try await useCase.execute(classId: classes[index].id)
                    classes.remove(at: index)
                } catch {
                    print("Error deleting class: \(error)")
                }
            }
        }
    }
}

/// Empty state for classes
struct EmptyClassesView: View {
    let onAddClass: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)

            Text("No Classes Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Add your first class to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button(action: onAddClass) {
                Label("Add Class", systemImage: "plus")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ClassRow: View {
    let classItem: Class

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(classItem.name)
                .font(.headline)
            Text(classItem.courseCode)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

/// Notes tab
struct NotesTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            if let userId = appState.currentUser?.id {
                NotesListView(
                    viewModel: NotesListViewModel(
                        getNotesUseCase: GetNotesUseCase(noteRepository: appState.noteRepository),
                        deleteNoteUseCase: DeleteNoteUseCase(
                            noteRepository: appState.noteRepository),
                        classId: appState.studyMaterialClassID
                    ),
                    classId: appState.studyMaterialClassID,
                    userId: userId,
                    createNoteUseCase: CreateNoteUseCase(noteRepository: appState.noteRepository),
                    updateNoteUseCase: UpdateNoteUseCase(noteRepository: appState.noteRepository)
                )
            } else {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Text("Please log in to view notes")
                        .foregroundColor(.white)
                }
            }
        }
    }
}

/// Note row view
struct NoteRowView: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(note.title)
                .font(.headline)

            Text(note.content.prefix(100))
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            if !note.tags.isEmpty {
                HStack(spacing: 4) {
                    ForEach(note.tags.prefix(3), id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Flashcards tab
struct FlashcardsTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            if let userId = appState.currentUser?.id {
                FlashcardListView(
                    viewModel: FlashcardListViewModel(
                        getFlashcardsUseCase: GetFlashcardsUseCase(
                            flashcardRepository: appState.flashcardRepository),
                        updateFlashcardUseCase: UpdateFlashcardUseCase(
                            flashcardRepository: appState.flashcardRepository),
                        createFlashcardUseCase: CreateFlashcardUseCase(
                            flashcardRepository: appState.flashcardRepository),
                        classId: appState.studyMaterialClassID,
                        userId: userId
                    )
                )
            } else {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Text("Please log in to view flashcards")
                        .foregroundColor(.white)
                }
            }
        }
    }
}

/// Flashcard row view
struct FlashcardRowView: View {
    let flashcard: Flashcard

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(flashcard.front)
                .font(.headline)
            Text(flashcard.back)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 4)
    }
}

/// Empty state for flashcards
struct EmptyFlashcardsView: View {
    let onCreateFlashcard: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 70))
                    .foregroundColor(.green)

                Text("No Flashcards Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)

                Text("Create notes and generate flashcards to start studying")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Button(action: onCreateFlashcard) {
                    Text("Create Flashcard")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(minWidth: 180, minHeight: 44)
                        .background(Color(red: 0.73, green: 0.33, blue: 0.83))
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
                .padding(.top, 10)
            }
        }
    }
}

/// Grades tab
struct GradesTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            if let userId = appState.currentUser?.id {
                GradeTrackerView(
                    viewModel: GradeTrackerViewModel(
                        calculateGPAUseCase: CalculateGPAUseCase(
                            classRepository: appState.classRepository,
                            assignmentRepository: appState.assignmentRepository
                        ),
                        calculateClassGradeUseCase: CalculateClassGradeUseCase(
                            assignmentRepository: appState.assignmentRepository
                        ),
                        getGradeAnalyticsUseCase: GetGradeAnalyticsUseCase(
                            classRepository: appState.classRepository,
                            assignmentRepository: appState.assignmentRepository
                        ),
                        classRepository: appState.classRepository,
                        assignmentRepository: appState.assignmentRepository,
                        userId: userId
                    )
                )
            } else {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Text("Please log in to view grades")
                        .foregroundColor(.white)
                }
            }
        }
    }
}

/// Study Groups tab
struct StudyGroupsTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            if let userId = appState.currentUser?.id {
                // Use current user's college ID, or default for testing
                let rawCollegeId = appState.currentUser?.collegeId ?? ""
                let collegeId = rawCollegeId.isEmpty ? "Boise State University" : rawCollegeId
                StudyGroupsView(
                    activity: GroupActivity(
                        groups: appState.studyGroupRepository,
                        messages: appState.groupMessageRepository,
                        sessions: appState.studySessionRepository,
                        senderName: appState.currentUser?.name ?? "Student",
                        isDemo: appState.isDemo),
                    viewModel: StudyGroupListViewModel(
                        getStudyGroupsUseCase: GetStudyGroupsUseCase(
                            studyGroupRepository: appState.studyGroupRepository),
                        joinStudyGroupUseCase: JoinStudyGroupUseCase(
                            studyGroupRepository: appState.studyGroupRepository),
                        leaveStudyGroupUseCase: LeaveStudyGroupUseCase(
                            studyGroupRepository: appState.studyGroupRepository),
                        deleteStudyGroupUseCase: DeleteStudyGroupUseCase(
                            studyGroupRepository: appState.studyGroupRepository),
                        studyGroupRepository: appState.studyGroupRepository,
                        userId: userId,
                        collegeId: collegeId
                    ),
                    createStudyGroupUseCase: CreateStudyGroupUseCase(
                        studyGroupRepository: appState.studyGroupRepository),
                    searchUsersUseCase: SearchUsersUseCase(
                        userRepository: appState.userRepository),
                    inviteUserToGroupUseCase: InviteUserToGroupUseCase(
                        studyGroupRepository: appState.studyGroupRepository,
                        userRepository: appState.userRepository),
                    leaveStudyGroupUseCase: LeaveStudyGroupUseCase(
                        studyGroupRepository: appState.studyGroupRepository),
                    deleteStudyGroupUseCase: DeleteStudyGroupUseCase(
                        studyGroupRepository: appState.studyGroupRepository),
                    updateStudyGroupUseCase: UpdateStudyGroupUseCase(
                        studyGroupRepository: appState.studyGroupRepository),
                    userId: userId,
                    collegeId: collegeId
                )
            } else {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Text("Please log in to view study groups")
                        .foregroundColor(.white)
                }
            }
        }
    }
}

/// Profile tab
struct ProfileTab: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Group {
            if appState.isAuthenticated {
                ProfileView(viewModel: ProfileViewModel(appState: appState))
            } else {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Text("Please log in to view profile")
                        .foregroundColor(.white)
                }
            }
        }
    }
}

// Notification names
extension Notification.Name {
    static let userDidLogin = Notification.Name("userDidLogin")
}
