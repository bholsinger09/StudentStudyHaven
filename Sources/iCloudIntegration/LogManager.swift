import Foundation
#if os(iOS)
import UIKit
#endif

/// FileManager-based logging system for tracking app execution flow
/// Logs are written to app's Documents folder for later inspection
public class LogManager {
    public static let shared = LogManager()
    
    private var logFile: FileHandle?
    private var logFileURL: URL?
    private let dateFormatter = ISO8601DateFormatter()
    private let fileManager = FileManager.default
    private let queue = DispatchQueue(label: "com.studentstudyhaven.logging", attributes: .concurrent)
    
    private init() {
        setupLogFile()
    }
    
    /// Initialize logging to file
    private func setupLogFile() {
        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            print("❌ LogManager: Cannot access Documents folder")
            return
        }
        
        let timestamp = Date().formatted(date: .abbreviated, time: .standard).replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
        logFileURL = documentsURL.appendingPathComponent("StudentStudyHaven_\(timestamp).log")
        
        guard let logFileURL = logFileURL else { return }
        
        // Create log file if it doesn't exist
        if !fileManager.fileExists(atPath: logFileURL.path) {
            fileManager.createFile(atPath: logFileURL.path, contents: nil)
        }
        
        // Open file for writing
        do {
            logFile = try FileHandle(forWritingTo: logFileURL)
            logFile?.seekToEndOfFile()
            
            #if os(iOS)
            let deviceName = UIDevice.current.name
            let osVersion = UIDevice.current.systemVersion
            #else
            let deviceName = "Mac"
            let osV = ProcessInfo.processInfo.operatingSystemVersion
            let osVersion = "\(osV.majorVersion).\(osV.minorVersion).\(osV.patchVersion)"
            #endif
            
            let appVersion = Bundle.main.appVersion
            let appBuild = Bundle.main.appBuild
            
            let header = """
            ================================================================================
            StudentStudyHaven Debug Log
            Session Started: \(Date().ISO8601Format())
            Device: \(deviceName)
            OS: \(osVersion)
            App Version: \(appVersion)
            Build: \(appBuild)
            ================================================================================
            
            """
            write(header)
            print("✅ LogManager: Logging initialized at \(logFileURL.lastPathComponent)")
        } catch {
            print("❌ LogManager: Failed to open log file - \(error)")
        }
    }
    
    /// Write a log entry to file
    public func log(_ message: String, level: String = "INFO") {
        let timestamp = dateFormatter.string(from: Date())
        let logEntry = "[\(timestamp)] [\(level)] \(message)\n"
        write(logEntry)
        
        // Also print to console for immediate visibility
        print("📋 \(message)")
    }
    
    /// Log group creation start
    public func logGroupCreationStart(name: String, classId: String, userId: String) {
        log("""
        ╔════════════════════════════════════════════════════════════
        ║ GROUP CREATION STARTED
        ║ Name: \(name)
        ║ ClassId: \(classId)
        ║ CreatedBy (userId): \(userId)
        ╚════════════════════════════════════════════════════════════
        """, level: "FLOW")
    }
    
    /// Log study group model created
    public func logStudyGroupModel(_ group: String, id: String, memberIds: [String]) {
        log("""
        ├─ StudyGroup Model Created
        │  ├─ ID: \(id)
        │  ├─ Name: \(group)
        │  ├─ MemberIds: \(memberIds)
        │  └─ MemberCount: \(memberIds.count)
        """, level: "PAYLOAD")
    }
    
    /// Log CKRecord creation
    public func logCKRecordCreated(recordType: String, recordId: String, fields: [String: String]) {
        var fieldStr = ""
        for (key, value) in fields.sorted(by: { $0.key < $1.key }) {
            fieldStr += "\n        │  ├─ \(key): \(value)"
        }
        
        log("""
        ├─ CKRecord Created
        │  ├─ Type: \(recordType)
        │  ├─ ID: \(recordId)
        │  ├─ Fields:\(fieldStr)
        """, level: "PAYLOAD")
    }
    
    /// Log save attempt to CloudKit
    public func logCloudKitSaveAttempt(recordId: String) {
        log("├─ Attempting CloudKit Save...", level: "CLOUDKIT")
    }
    
    /// Log successful CloudKit save
    public func logCloudKitSaveSuccess(recordId: String) {
        log("""
        ├─ ✅ CloudKit Save Successful
        │  └─ Record ID: \(recordId)
        """, level: "CLOUDKIT")
    }
    
    /// Log CloudKit save error
    public func logCloudKitSaveError(recordId: String, error: String, errorCode: Int? = nil, domain: String? = nil) {
        var details = ""
        if let code = errorCode {
            details += "\n        │  ├─ Error Code: \(code)"
        }
        if let errorDomain = domain {
            details += "\n        │  ├─ Error Domain: \(errorDomain)"
        }
        
        log("""
        ├─ ❌ CloudKit Save Failed
        │  ├─ Record ID: \(recordId)
        │  ├─ Error: \(error)\(details)
        """, level: "CLOUDKIT")
    }
    
    /// Log refresh attempt
    public func logRefreshStart(userId: String) {
        log("├─ Refreshing Groups List (userId: \(userId))...", level: "REFRESH")
    }
    
    /// Log refresh success
    public func logRefreshSuccess(count: Int) {
        log("""
        ├─ ✅ Refresh Complete
        │  └─ Groups Found: \(count)
        """, level: "REFRESH")
    }
    
    /// Log refresh error
    public func logRefreshError(_ error: String) {
        log("├─ ⚠️ Refresh Failed: \(error)", level: "REFRESH")
    }
    
    /// Log group creation completion
    public func logGroupCreationComplete(groupId: String) {
        log("""
        ╔════════════════════════════════════════════════════════════
        ║ GROUP CREATION COMPLETED SUCCESSFULLY
        ║ Group ID: \(groupId)
        ╚════════════════════════════════════════════════════════════
        
        """, level: "FLOW")
    }
    
    /// Log group creation failure
    public func logGroupCreationFailed(_ error: String) {
        log("""
        ╔════════════════════════════════════════════════════════════
        ║ GROUP CREATION FAILED
        ║ Error: \(error)
        ╚════════════════════════════════════════════════════════════
        
        """, level: "ERROR")
    }
    
    /// Get the log file URL
    public func getLogFileURL() -> URL? {
        return logFileURL
    }
    
    /// Get log file contents as string
    public func getLogContents() -> String? {
        guard let logFileURL = logFileURL else { return nil }
        return try? String(contentsOf: logFileURL, encoding: .utf8)
    }
    
    /// Write data to log file
    private func write(_ text: String) {
        guard let data = text.data(using: .utf8) else { return }
        logFile?.write(data)
    }
    
    /// Export log file via email or share
    public func exportLogs() -> URL? {
        return logFileURL
    }
}

// MARK: - Bundle Extensions

extension Bundle {
    public var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }
    
    public var appBuild: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
    }
}
