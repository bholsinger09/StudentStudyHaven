import CloudKit
import Foundation

/// CloudKitManager handles all iCloud/CloudKit operations
/// This is the iOS replacement for Firebase services
public actor CloudKitManager {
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
        do {
            let recordID = try await container.userRecordID()
            self.isSignedIn = true
            
            print("✅ CloudKit initialized successfully")
            print("   User: \(recordID.recordName)")
        } catch {
            self.isSignedIn = false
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
            print("💾 CloudKitManager.save() - Saving record: \(record.recordID.recordName)")
            let savedRecord = try await privateDatabase.save(record)
            print("✅ CloudKitManager.save() - Successfully saved: \(record.recordID.recordName)")
            return savedRecord
        } catch {
            let nsError = error as NSError
            print("❌ CloudKitManager.save() - ERROR: \(error)")
            print("   Domain: \(nsError.domain)")
            print("   Code: \(nsError.code)")
            print("   Description: \(error.localizedDescription)")
            
            // Log specific error codes
            if nsError.domain == "CKErrorDomain" {
                switch nsError.code {
                case 1:
                    print("   ERROR CODE 1: User is not authenticated. Check iCloud sign-in!")
                case 9:
                    print("   ERROR CODE 9: Authentication required")
                case 25:
                    print("   ERROR CODE 25: Request rate limited")
                default:
                    print("   ERROR CODE: \(nsError.code) (\(nsError.code))")
                }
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
        print("🌐 CloudKitManager.query() - recordType: \(recordType), predicate: \(predicate)")
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = CKQuery(recordType: recordType, predicate: predicate)
            let operation = CKQueryOperation(query: query)
            
            var results: [CKRecord] = []
            
            operation.recordMatchedBlock = { _, result in
                if case .success(let record) = result {
                    print("   📦 Query matched record: \(record.recordID.recordName)")
                    results.append(record)
                }
            }
            
            operation.queryResultBlock = { result in
                do {
                    _ = try result.get()
                    print("🌐 CloudKitManager.query() - Completed with \(results.count) results")
                    continuation.resume(returning: results)
                } catch {
                    let nsError = error as NSError
                    // Ignore cancelled operations (code 20)
                    if nsError.code == 20 {
                        print("⚠️ CloudKitManager.query() - Operation cancelled (expected on view dismiss)")
                        continuation.resume(returning: results) // Return partial results
                    } else {
                        print("❌ CloudKitManager.query() - Error: \(error)")
                        continuation.resume(throwing: CloudKitError.networkError(error))
                    }
                }
            }
            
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
