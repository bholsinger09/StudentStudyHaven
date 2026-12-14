import Core
import Foundation

#if canImport(UIKit)
import AuthenticationServices
import UIKit

/// Coordinates Sign in with Apple authentication flow
@MainActor
public final class AppleSignInCoordinator: NSObject {
    private let authRepository: AuthRepositoryProtocol
    private var continuation: CheckedContinuation<AuthSession, Error>?

    #if DEBUG
    private var attempt = 0
    private var started: TimeInterval = 0
    #endif

    private func trace(_ event: StaticString, error: Error? = nil) {
        #if DEBUG
        let elapsed = Int((ProcessInfo.processInfo.systemUptime - started) * 1000)
        let prefix = "[AppleSignIn] attempt=\(attempt) +\(elapsed)ms"
        print("\(prefix) \(event)")
        // Only allow known domains and numeric codes. Never dump userInfo or credentials.
        let domains = ["com.apple.AuthenticationServices.AuthorizationError", "AKAuthenticationError",
                       "AKAuthenticationServerError", "NSURLErrorDomain", "NSCocoaErrorDomain",
                       "NSOSStatusErrorDomain", "kCFErrorDomainCFNetwork", "ACErrorDomain"]
        var cause = error as NSError?
        for level in 0..<5 {
            guard let current = cause else { break }
            let domain = domains.contains(current.domain) ? current.domain : "other"
            print("\(prefix) cause[\(level)] domain=\(domain) code=\(current.code)")
            cause = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        #endif
    }

    public init(authRepository: AuthRepositoryProtocol) {
        self.authRepository = authRepository
    }

    public func signIn() async throws -> AuthSession {
        #if DEBUG
        attempt += 1
        started = ProcessInfo.processInfo.systemUptime
        #if targetEnvironment(simulator)
        trace("Starting simulator authorization")
        #else
        trace("Starting device authorization")
        #endif
        print("[AppleSignIn] iOS=\(UIDevice.current.systemVersion) bundle=\(Bundle.main.bundleIdentifier ?? "unknown")")
        #endif
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            performSignIn()
        }
    }

    private func performSignIn() {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        trace("Sending authorization request to Apple")
        controller.performRequests()
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    public func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            trace("Unexpected credential type")
            continuation?.resume(throwing: AppError.authenticationFailed("Invalid Apple ID credential"))
            return
        }

        trace("Apple credential received, starting app session")
        Task {
            do {
                let userID = appleIDCredential.user
                let email = appleIDCredential.email ?? "\(userID)@appleid.local"
                let fullName = appleIDCredential.fullName?.givenName
                let session = try await authRepository.loginWithAppleID(appleUserID: userID, email: email, fullName: fullName)
                trace("App session ready")
                continuation?.resume(returning: session)
            } catch {
                trace("App session failed", error: error)
                continuation?.resume(throwing: error)
            }
        }
    }

    public func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        trace("Apple authorization failed before app session", error: error)
        let appError: Error
        if let asError = error as? ASAuthorizationError {
            let message: String
            switch asError.code {
            case .canceled:
                message = "Sign in with Apple was cancelled"
            case .failed:
                message = "Sign in with Apple failed"
            case .invalidResponse:
                message = "Invalid response from Apple"
            case .notHandled:
                message = "Sign in request not handled"
            case .unknown:
                message = "Unknown error occurred"
            default:
                message = asError.localizedDescription
            }
            appError = AppError.authenticationFailed(message)
        } else {
            appError = error
        }
        continuation?.resume(throwing: appError)
    }

    public func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        if let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first?
            .windows
            .first(where: { $0.isKeyWindow }) {
            trace("Using key window")
            return window
        }
        // Fallback for edge cases
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
            trace("Using key window")
            return window
        }
        // Last resort
        trace("No key window available, using fallback")
        return UIWindow()
    }
}

#else
@MainActor
public final class AppleSignInCoordinator {
    private let authRepository: AuthRepositoryProtocol

    public init(authRepository: AuthRepositoryProtocol) {
        self.authRepository = authRepository
    }

    public func signIn() async throws -> AuthSession {
        throw AppError.authenticationFailed("Sign in with Apple is only available on iOS")
    }
}
#endif
