import Core
import Foundation

/// Mock implementation of AuthRepository for development and testing
public final class MockAuthRepositoryImpl: AuthRepositoryProtocol {
    package static let demoUserID = "demo-user-123"
    private var currentSession: AuthSession?
    private var users: [String: (User, String)] = [:]  // email -> (user, password)
    private var appleUsers: [String: User] = [:]  // appleUserID -> user

    public init() {
        // Pre-populate with a default test user for demos and code reviews
        let testUser = User(
            id: Self.demoUserID,
            email: "demo@studyhaven.com",
            name: "Demo User",
            collegeId: "Boise State University"
        )
        users["demo@studyhaven.com"] = (testUser, "demo123")
    }

    public func login(credentials: LoginCredentials) async throws -> AuthSession {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000)

        guard let (user, password) = users[credentials.email] else {
            throw AppError.invalidCredentials
        }

        guard password == credentials.password else {
            throw AppError.invalidCredentials
        }

        let session = AuthSession(
            user: user,
            token: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(3600)
        )

        currentSession = session
        return session
    }

    public func register(data: RegistrationData) async throws -> AuthSession {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000)

        guard users[data.email] == nil else {
            throw AppError.emailAlreadyExists
        }

        let user = User(
            id: UUID().uuidString,
            email: data.email,
            name: data.name,
            collegeId: data.collegeId
        )

        users[data.email] = (user, data.password)

        let session = AuthSession(
            user: user,
            token: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(3600)
        )

        currentSession = session
        return session
    }

    public func loginWithAppleID(appleUserID: String, email: String, fullName: String?) async throws -> AuthSession {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000)

        // Check if this Apple ID has signed in before
        if let existingUser = appleUsers[appleUserID] {
            let session = AuthSession(
                user: existingUser,
                token: UUID().uuidString,
                expiresAt: Date().addingTimeInterval(3600)
            )
            currentSession = session
            return session
        }

        // First time signing in with this Apple ID - create new user
        let newUser = User(
            id: appleUserID,
            email: email,
            name: fullName ?? "Apple User",
            collegeId: ""
        )

        appleUsers[appleUserID] = newUser

        let session = AuthSession(
            user: newUser,
            token: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(3600)
        )

        currentSession = session
        return session
    }


    public func logout() async throws {
        currentSession = nil
    }

    public func getCurrentSession() async -> AuthSession? {
        return currentSession
    }

    public func refreshToken() async throws -> AuthSession {
        guard let session = currentSession else {
            throw AppError.unauthorized
        }

        let newSession = AuthSession(
            user: session.user,
            token: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(3600)
        )

        currentSession = newSession
        return newSession
    }
}
