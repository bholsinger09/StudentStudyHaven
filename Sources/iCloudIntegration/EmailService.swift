import Foundation

/// Handles sending alert emails via SendGrid API
public class EmailService {
    public static let shared = EmailService()
    
    // SendGrid API key for sending error alerts
    // Get it from: https://sendgrid.com/ → Settings → API Keys
    private let sendGridApiKey: String = ProcessInfo.processInfo.environment["SENDGRID_API_KEY"] ?? ""
    private let sendGridBaseURL = "https://api.sendgrid.com/v3/mail/send"
    private let fromEmail = "alerts@studentstudyhaven.app"
    private let toEmail = "bholsinger@hotmail.com"
    
    private init() {}
    
    /// Send an error alert email
    public func sendErrorAlert(
        errorType: String,
        errorMessage: String,
        timestamp: Date = Date()
    ) async throws {
        guard !sendGridApiKey.isEmpty else {
            print("⚠️ EmailService: SendGrid API key not configured. Skipping email.")
            LogManager.shared.log("⚠️ EmailService: SendGrid API key not configured", level: "WARN")
            return
        }
        
        let subject = "🚨 StudentStudyHaven: CloudKit Connection Error"
        let content = buildEmailContent(errorType: errorType, errorMessage: errorMessage, timestamp: timestamp)
        
        let payload: [String: Any] = [
            "personalizations": [
                [
                    "to": [["email": toEmail]],
                    "subject": subject
                ]
            ],
            "from": [
                "email": fromEmail,
                "name": "StudentStudyHaven Alerts"
            ],
            "content": [
                [
                    "type": "text/html",
                    "value": content
                ]
            ]
        ]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: payload)
            var request = URLRequest(url: URL(string: sendGridBaseURL)!)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(sendGridApiKey)", forHTTPHeaderField: "Authorization")
            request.httpBody = jsonData
            
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 202 {
                LogManager.shared.log("✅ EmailService: Alert email sent successfully", level: "INFO")
                print("✅ EmailService: Alert email sent to \(toEmail)")
            } else if let httpResponse = response as? HTTPURLResponse {
                LogManager.shared.log("❌ EmailService: Failed to send email (HTTP \(httpResponse.statusCode))", level: "ERROR")
                print("❌ EmailService: HTTP \(httpResponse.statusCode)")
            }
        } catch {
            LogManager.shared.log("❌ EmailService: Error sending email - \(error.localizedDescription)", level: "ERROR")
            print("❌ EmailService: \(error)")
        }
    }
    
    private func buildEmailContent(
        errorType: String,
        errorMessage: String,
        timestamp: Date
    ) -> String {
        let dateFormatter = ISO8601DateFormatter()
        let timeString = dateFormatter.string(from: timestamp)
        
        return """
        <html>
            <head>
                <style>
                    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Arial, sans-serif; }
                    .container { max-width: 600px; margin: 0 auto; padding: 20px; }
                    .header { background: #ff5252; color: white; padding: 20px; border-radius: 8px 8px 0 0; }
                    .body { background: #f5f5f5; padding: 20px; }
                    .error-box { background: #fff; padding: 15px; border-left: 4px solid #ff5252; margin: 10px 0; }
                    .label { font-weight: bold; color: #666; }
                    .value { color: #333; margin-bottom: 10px; }
                    .footer { font-size: 12px; color: #999; margin-top: 20px; }
                </style>
            </head>
            <body>
                <div class="container">
                    <div class="header">
                        <h2>🚨 StudentStudyHaven CloudKit Error</h2>
                    </div>
                    <div class="body">
                        <div class="error-box">
                            <div class="label">Error Type:</div>
                            <div class="value">\(errorType)</div>
                            
                            <div class="label">Message:</div>
                            <div class="value">\(errorMessage)</div>
                            
                            <div class="label">Timestamp:</div>
                            <div class="value">\(timeString)</div>
                        </div>
                        
                        <p>This is an automated alert from your StudentStudyHaven app. If you receive multiple alerts in a short period, there may be a connection issue with CloudKit.</p>
                        
                        <div class="footer">
                            <p>If you did not expect this email or want to disable alerts, check your app Settings → Debug Options.</p>
                        </div>
                    </div>
                </div>
            </body>
        </html>
        """
    }
}
