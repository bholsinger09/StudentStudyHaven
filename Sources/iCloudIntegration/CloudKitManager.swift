import CloudKit
import Foundation

/// CloudKitManager handles all iCloud/CloudKit operations
/// This is the iOS replacement for Firebase services
public actor CloudKitManager {
    private nonisolated let logManager = LogManager.shared
    public static let shared = CloudKitManager()

    private let container: CKContainer
    private let privateDatabase: CKDatabase
    
    public private(set) var isSignedIn = false
    
    public enum CloudKitError: LocalizedError {
        case notSignedIn
        case recordNotFound
        case networkError(Error)
        case invalidData(String)
        case unknownError(Error)
        
        public var errorDescription: String? {
            switch self {
            case .notSignedIn:
                return "User is not signed into iCloud"
            case .recordNotFound:
                return "Record not found in CloudKit"
            case .networkError(let error):
                return "Network error: \(error.localizedDescription)"
            case .invalidData(let message):
                return "Invalid data: \(message)"
            case .unknownError(let error):
                return "Unknown error: \(error.localizedDescription)"
            }
        }
    }
    
    private init() {
        self.container = CKContainer.default()
        self.privateDatabase = container.privateCloudDatabase
    }
    
    /// Initialize CloudKit - Check sign-in status
    public func initialize() async throws {
        print("🔐 CloudKitManager.initialize() - Starting initialization")
        
        do {
            // Get user record ID to verify authentication
            let recordID = try await container.userRecordID()
            self.isSignedIn = true
            
            print("✅ CloudKitManager: Successfully authenticated to iCloud")
            print("   User Record ID: \(recordID.recordName)")
            print("   Zone ID: \(recordID.zoneID)")
            print("   Container: \(container.containerIdentifier ?? "unknown")")
            print("✅ CloudKit initialized successfully")
        } catch {
            self.isSignedIn = false
            let nsError = error as NSError
            print("❌ CloudKitManager.initialize() - FAILED to authenticate")
            print("   Error: \(error)")
            print("   Domain: \(nsError.domain)")
            print("   Code: \(nsError.code)")
            print("   Description: \(error.localizedDescription)")
            
            if nsError.domain == "CKErrorDomain" {
                switch nsError.code {
                case 1:
                    print("   🔴 ERROR CODE 1: User is NOT signed into iCloud!")
                case 9:
                    print("   🔴 ERROR CODE 9: Authentication required!")
                case 11:
                    print("   🔴 ERROR CODE 11: User deleted, iCloud unavailable!")
                default:
                    print("   🔴 ERROR CODE: \(nsError.code)")
                }
            }
            
            throw CloudKitError.notSignedIn
        }
    }
    
    /// Fetch a record from private database
    public func fetchRecord(withID recordID: CKRecord.ID) async throws -> CKRecord {
        do {
            return try await privateDatabase.record(for: recordID)
        } catch {
            throw CloudKitError.networkError(error)
        }
    }
    
    /// Save a record to private database
    public func save(record: CKRecord) async throws -> CKRecord {
        do {
            let logMsg = "💾 CloudKitManager.save() - Saving record: \(record.recordID.recordName)\n   Record Type: \(record.recordType)\n   Zone: \(record.recordID.zoneID)\n   Container ID: \(container.containerIdentifier ?? "UNKNOWN")\n   Database: Private\n   Database Object: \(privateDatabase)\n   Database Config: \(privateDatabase.databaseScope)"
            logManager.log(logMsg, level: "INFO")
            
            var fieldsLog = "   Fields:"
            for key in record.allKeys() {
                if let value = record[key] {
                    fieldsLog += "\n      \(key): \(value)"
                } else {
                    fieldsLog += "\n      \(key): nil"
                }
            }
            logManager.log(fieldsLog, level: "INFO")
            
            logManager.log("💾 About to call privateDatabase.save()... Timestamp: \(Date().ISO8601Format())", level: "INFO")
            
            let savedRecord = try await privateDatabase.save(record)
            
            let successMsg = "✅ CloudKitManager.save() - Save returned successfully!\n   Returned Record ID: \(savedRecord.recordID.recordName)\n   Returned Record Type: \(savedRecord.recordType)\n   Returned Zone: \(savedRecord.recordID.zoneID)\n   Timestamp: \(Date().ISO8601Format())"
            logManager.log(successMsg, level: "INFO")
            
            return savedRecord
        } catch {
            let nsError = error as NSError
            var errorMsg = "❌ CloudKitManager.save() - EXCEPTION CAUGHT\n   Error: \(error)\n   Domain: \(nsError.domain)\n   Code: \(nsError.code)\n   Description: \(error.localizedDescription)\n   UserInfo Keys: \(nsError.userInfo.keys.joined(separator: ", "))"
            
            // Log all userinfo details
            for (key, value) in nsError.userInfo {
                errorMsg += "\n   UserInfo[\(key)]: \(value)"
            }
            
            var errorType = "Unknown CloudKit Error"
            // Log specific error codes and send alerts
            if nsError.domain == "CKErrorDomain" {
                switch nsError.code {
                case 1:
                    errorMsg += "\n   🔴 ERROR CODE 1: User is not authenticated. Check iCloud sign-in!"
                    errorType = "Authentication Required"
                case 9:
                    errorMsg += "\n   🔴 ERROR CODE 9: Authentication required"
                    errorType = "Authentication Error"
                case 11:
                    errorMsg += "\n   🔴 ERROR CODE 11: User deleted, iCloud unavailable"
                    errorType = "iCloud Unavailable"
                case 20:
                    errorMsg += "\n   🟠 ERROR CODE 20: Operation cancelled"
                    errorType = "Operation Cancelled"
                case 25:
                    errorMsg += "\n   🔴 ERROR CODE 25: Request rate limited"
                    errorType = "Rate Limited"
                case 30:
                    errorMsg += "\n   🔴 ERROR CODE 30: Constraint violation"
                    errorType = "Constraint Violation"
                default:
                    errorMsg += "\n   🔴 ERROR CODE: \(nsError.code)"
                    errorType = "CloudKit Error \(nsError.code)"
                }
            }
            
            logManager.log(errorMsg, level: "ERROR")
            
            // Record error for monitoring (this will send email if throttle interval has passed)
            Task {
                await ErrorMonitor.shared.recordError(
                    type: errorType,
                    message: error.localizedDescription
                )
            }
            
            throw CloudKitError.networkError(error)
        }
    }
    
    /// Delete a record from private database
    public func delete(recordID: CKRecord.ID) async throws {
        do {
            try await privateDatabase.deleteRecord(withID: recordID)
        } catch {
            throw CloudKitError.networkError(error)
        }
    }
    
    /// Query records from private database using CKQueryOperation
    public func query(recordType: String, predicate: NSPredicate = NSPredicate(value: true)) async throws -> [CKRecord] {
        let logMsg = "🌐 CloudKitManager.query() START\n   recordType: \(recordType)\n   predicate: \(predicate)\n   Database: \(privateDatabase)\n   Container: \(container.containerIdentifier ?? "UNKNOWN")"
        logManager.log(logMsg, level: "INFO")
        
        let logMgr = logManager  // Capture for closure
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = CKQuery(recordType: recordType, predicate: predicate)
            let operation = CKQueryOperation(query: query)
            
            var results: [CKRecord] = []
            
            operation.recordMatchedBlock = { _, result in
                if case .success(let record) = result {
                    let msg = "🌐 Query matched record: \(record.recordID.recordName)\n   Type: \(record.recordType)"
                    logMgr.log(msg, level: "INFO")
                    results.append(record)
                }
            }
            
            operation.queryResultBlock = { result in
                do {
                    _ = try result.get()
                    let completeMsg = "🌐 CloudKitManager.query() COMPLETED\n   Total Results: \(results.count)\n   RecordType: \(recordType)"
                    logMgr.log(completeMsg, level: "INFO")
                    continuation.resume(returning: results)
                } catch {
                    let nsError = error as NSError
                    // Ignore cancelled operations (code 20)
                    if nsError.code == 20 {
                        let msg = "⚠️ CloudKitManager.query() - Operation cancelled (expected on view dismiss)"
                        logMgr.log(msg, level: "WARN")
                        continuation.resume(returning: results) // Return partial results
                    } else {
                        let errMsg = "❌ CloudKitManager.query() ERROR\n   Error: \(error)\n   Domain: \(nsError.domain)\n   Code: \(nsError.code)\n   Description: \(error.localizedDescription)"
                        logMgr.log(errMsg, level: "ERROR")
                        
                        // Record error for monitoring (this will send email if throttle interval has passed)
                        Task {
                            let errorType = nsError.domain == "CKErrorDomain" ? "Query Error (Code \(nsError.code))" : "Network Error"
                            await ErrorMonitor.shared.recordError(
                                type: errorType,
                                message: "Failed to query \(recordType): \(error.localizedDescription)"
                            )
                        }
                        
                        continuation.resume(throwing: CloudKitError.networkError(error))
                    }
                }
            }
            
            logMgr.log("🌐 Adding query operation to database: \(operation)", level: "INFO")
            privateDatabase.add(operation)
        }
    }
    
    /// Subscribe to record type changes
    public func subscribe(toRecordType recordType: String) async throws {
        // Note: Subscriptions in CloudKit require push notifications to be set up
        // For now, we skip subscriptions to avoid crashes during initialization
        // Real-time updates can be implemented via manual polling if needed
        print("ℹ️  Subscriptions disabled (requires push notification setup)")
    }
    
    /// Get current user's record ID
    public func getCurrentUserID() async throws -> CKRecord.ID {
        do {
            return try await container.userRecordID()
        } catch {
            throw CloudKitError.notSignedIn
        }
    }
}
