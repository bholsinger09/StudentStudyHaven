import Foundation

/// Monitors CloudKit errors and sends throttled email alerts
/// Only sends emails every 5 minutes max to avoid spam
public actor ErrorMonitor {
    public static let shared = ErrorMonitor()
    
    private struct ErrorRecord {
        let type: String
        let message: String
        let timestamp: Date
        let userId: String?
    }
    
    private var errorHistory: [ErrorRecord] = []
    private var lastEmailSentTime: Date?
    private var isUserLoggedIn = false
    
    private let emailThrottleInterval: TimeInterval = 5 * 60 // 5 minutes
    private let errorRetentionWindow: TimeInterval = 5 * 60 // Keep errors for 5 minutes
    
    private init() {}
    
    /// Update user login status
    public func setUserLoggedIn(_ isLoggedIn: Bool) {
        self.isUserLoggedIn = isLoggedIn
        if !isLoggedIn {
            // Clear error history when user logs out
            errorHistory.removeAll()
            lastEmailSentTime = nil
        }
    }
    
    /// Record an error and potentially send an alert email
    public func recordError(
        type: String,
        message: String,
        userId: String? = nil
    ) {
        guard isUserLoggedIn else {
            return // Don't track errors if user isn't logged in
        }
        
        let error = ErrorRecord(
            type: type,
            message: message,
            timestamp: Date(),
            userId: userId
        )
        
        errorHistory.append(error)
        
        // Clean up old errors
        let cutoffTime = Date().addingTimeInterval(-errorRetentionWindow)
        errorHistory.removeAll { $0.timestamp < cutoffTime }
        
        // Check if we should send an email
        checkAndSendEmailAlert(userId: userId)
    }
    
    /// Check if enough time has passed to send another alert email
    private func checkAndSendEmailAlert(userId: String?) {
        let now = Date()
        
        // Check throttle - only send every 5 minutes
        if let lastSent = lastEmailSentTime {
            let timeSinceLastEmail = now.timeIntervalSince(lastSent)
            if timeSinceLastEmail < emailThrottleInterval {
                return // Too soon to send another email
            }
        }
        
        // Get recent errors (last 5 minutes)
        let recentErrors = errorHistory.filter { error in
            now.timeIntervalSince(error.timestamp) < errorRetentionWindow
        }
        
        guard !recentErrors.isEmpty else {
            return // No recent errors to report
        }
        
        // Update last sent time
        lastEmailSentTime = now
        
        // Send email asynchronously
        Task {
            let errorSummary = summarizeErrors(recentErrors)
            await sendAlert(
                errorType: errorSummary.type,
                errorMessage: errorSummary.message,
                userId: userId
            )
        }
    }
    
    private func summarizeErrors(_ errors: [ErrorRecord]) -> (type: String, message: String) {
        if errors.count == 1, let error = errors.first {
            return (type: error.type, message: error.message)
        }
        
        // Group errors by type
        var typeCount: [String: Int] = [:]
        for error in errors {
            typeCount[error.type, default: 0] += 1
        }
        
        let summary = typeCount
            .sorted { $0.value > $1.value }
            .map { "\($0.key): \($0.value) occurrence(s)" }
            .joined(separator: "\n")
        
        return (
            type: "Multiple CloudKit Errors",
            message: "Multiple errors detected in the last 5 minutes:\n\n\(summary)\n\nLast error: \(errors.last?.message ?? "Unknown")"
        )
    }
    
    private func sendAlert(errorType: String, errorMessage: String, userId: String?) {
        Task {
            do {
                await MainActor.run {
                    LogManager.shared.log("📧 ErrorMonitor: Sending error alert email...", level: "INFO")
                }
                
                try await EmailService.shared.sendErrorAlert(
                    errorType: errorType,
                    errorMessage: errorMessage
                )
                
                await MainActor.run {
                    LogManager.shared.log("✅ ErrorMonitor: Alert email sent", level: "INFO")
                }
            } catch {
                await MainActor.run {
                    LogManager.shared.log("❌ ErrorMonitor: Failed to send alert - \(error.localizedDescription)", level: "ERROR")
                }
            }
        }
    }
    
    /// Get error statistics for debugging
    public func getErrorStats() -> (totalErrors: Int, recentErrors: Int, lastEmailSent: Date?) {
        let now = Date()
        let recentCount = errorHistory.filter { error in
            now.timeIntervalSince(error.timestamp) < errorRetentionWindow
        }.count
        
        return (
            totalErrors: errorHistory.count,
            recentErrors: recentCount,
            lastEmailSent: lastEmailSentTime
        )
    }
}
