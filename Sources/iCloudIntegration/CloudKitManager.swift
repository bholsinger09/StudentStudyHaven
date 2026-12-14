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
        case queryFailed(String, Error)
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
            case .queryFailed(let recordType, let error):
                return "CloudKit couldn’t load \(recordType) records. \(error.localizedDescription)"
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
        #if DEBUG
        print("🔐 CloudKitManager.initialize() - Starting initialization")
        print("   Container ID: \(container.containerIdentifier ?? "unknown")")
        print("   Database Scope: \(privateDatabase.databaseScope)")
        print("   BUILD MODE: DEBUG (uses Development CloudKit environment)")
        print("   ℹ️  To test Production: Build Release archive and upload to TestFlight")
        #endif
        
        do {
            // Get user record ID to verify authentication
            let recordID = try await container.userRecordID()
            self.isSignedIn = true
            
            #if DEBUG
            print("✅ CloudKitManager: Successfully authenticated to iCloud")
            print("   User Record ID: \(recordID.recordName)")
            print("   Zone ID: \(recordID.zoneID)")
            print("   Container: \(container.containerIdentifier ?? "unknown")")
            print("✅ CloudKit initialized successfully")
            #endif
        } catch {
            self.isSignedIn = false
            let nsError = error as NSError
            #if DEBUG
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
            #endif
            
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
    
    /// Apply modeled fields to the server record so CloudKit receives its change tag.
    public func update(_ draft: CKRecord, optionalFields: [String]) async throws {
        let current = try await fetchRecord(withID: draft.recordID)
        guard current.recordType == draft.recordType else {
            throw CloudKitError.invalidData("Unexpected record type")
        }
        for field in Set(draft.allKeys() + optionalFields) {
            current[field] = draft[field]
        }
        _ = try await save(record: current)
    }

    /// Save a record to private database
    public func save(record: CKRecord) async throws -> CKRecord {
        do {
            let logMsg = "💾 CloudKitManager.save() - Saving record: \(record.recordID.recordName)\n   Record Type: \(record.recordType)\n   Zone: \(record.recordID.zoneID)\n   Container ID: \(container.containerIdentifier ?? "UNKNOWN")\n   Database: Private\n   Database Object: \(privateDatabase)\n   Database Config: \(privateDatabase.databaseScope)"
            logManager.log(logMsg, level: "INFO")
            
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
            
            // Log specific error codes
            if nsError.domain == "CKErrorDomain" {
                switch nsError.code {
                case 1:
                    errorMsg += "\n   🔴 ERROR CODE 1: User is not authenticated. Check iCloud sign-in!"
                case 9:
                    errorMsg += "\n   🔴 ERROR CODE 9: Authentication required"
                case 11:
                    errorMsg += "\n   🔴 ERROR CODE 11: User deleted, iCloud unavailable"
                case 20:
                    errorMsg += "\n   🟠 ERROR CODE 20: Operation cancelled"
                case 25:
                    errorMsg += "\n   🔴 ERROR CODE 25: Request rate limited"
                case 30:
                    errorMsg += "\n   🔴 ERROR CODE 30: Constraint violation"
                default:
                    errorMsg += "\n   🔴 ERROR CODE: \(nsError.code)"
                }
            }
            
            logManager.log(errorMsg, level: "ERROR")
            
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
    
    /// Consume every page before callers filter or sort the results locally.
    public func query(recordType: String, predicate: NSPredicate = NSPredicate(value: true)) async throws -> [CKRecord] {
        let query = CKQuery(recordType: recordType, predicate: predicate)
        var records: [CKRecord] = []
        do {
            var page = try await privateDatabase.records(matching: query)
            while true {
                try Task.checkCancellation()
                for (_, result) in page.matchResults {
                    records.append(try result.get())
                }
                guard let cursor = page.queryCursor else { return records }
                page = try await privateDatabase.records(continuingMatchFrom: cursor)
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            #if DEBUG
            let failure = error as NSError
            print("CloudKit private query failed for \(recordType) (\(failure.domain) \(failure.code))")
            #endif
            throw CloudKitError.queryFailed(recordType, error)
        }
    }

    /// Subscribe to record type changes
    public func subscribe(toRecordType recordType: String) async throws {
        // Note: Subscriptions in CloudKit require push notifications to be set up
        // For now, we skip subscriptions to avoid crashes during initialization
        // Real-time updates can be implemented via manual polling if needed
        #if DEBUG
        print("ℹ️  Subscriptions disabled (requires push notification setup)")
        #endif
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
