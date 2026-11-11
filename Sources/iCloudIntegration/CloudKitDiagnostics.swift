import Foundation
import Network
import CloudKit

/// Diagnoses CloudKit connectivity issues
public class CloudKitDiagnostics {
    public static let shared = CloudKitDiagnostics()
    
    private let monitor = NWPathMonitor()
    private var isNetworkConnected = true
    private let queue = DispatchQueue(label: "com.studentstudyhaven.diagnostics", attributes: .concurrent)
    
    private init() {
        setupNetworkMonitoring()
    }
    
    private func setupNetworkMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.updateNetworkStatus(path)
        }
        
        let monitorQueue = DispatchQueue(label: "com.studentstudyhaven.network-monitor")
        monitor.start(queue: monitorQueue)
    }
    
    private func updateNetworkStatus(_ path: NWPath) {
        self.isNetworkConnected = path.status == .satisfied
        if !isNetworkConnected {
            LogManager.shared.log("🔴 NETWORK OFFLINE - CloudKit operations will fail!", level: "ERROR")
        } else {
            LogManager.shared.log("🟢 NETWORK ONLINE - CloudKit should work", level: "INFO")
        }
    }
    
    /// Run full CloudKit diagnostics
    public func runDiagnostics() {
        LogManager.shared.log("🔍 CLOUDKIT DIAGNOSTICS - Starting full diagnostic check...", level: "INFO")
        
        // Check 1: Network
        checkNetwork()
        
        // Check 2: Container accessibility
        checkContainerAccess()
        
        // Check 3: Database status
        checkDatabaseStatus()
        
        // Check 4: Fetch a simple test record
        checkTestRecord()
        
        LogManager.shared.log("🔍 CLOUDKIT DIAGNOSTICS - Complete", level: "INFO")
    }
    
    private func checkNetwork() {
        let logMsg = "📡 NETWORK CHECK: Connected = \(isNetworkConnected)"
        LogManager.shared.log(logMsg, level: "INFO")
        
        if !isNetworkConnected {
            LogManager.shared.log("🔴 CRITICAL: Device is OFFLINE - CloudKit will not work!", level: "ERROR")
        }
    }
    
    private func checkContainerAccess() {
        let container = CKContainer.default()
        
        Task {
            do {
                let userRecordID = try await container.userRecordID()
                LogManager.shared.log("✅ CONTAINER ACCESS: User authenticated to CloudKit\n   User Record ID: \(userRecordID.recordName)", level: "INFO")
            } catch {
                let nsError = error as NSError
                LogManager.shared.log("❌ CONTAINER ACCESS FAILED\n   Error: \(error.localizedDescription)\n   Code: \(nsError.code)", level: "ERROR")
                
                if nsError.code == 1 {
                    LogManager.shared.log("🔴 CRITICAL: User not authenticated to iCloud - check Settings!", level: "ERROR")
                }
            }
        }
    }
    
    private func checkDatabaseStatus() {
        let container = CKContainer.default()
        let db = container.privateCloudDatabase
        
        LogManager.shared.log("📊 DATABASE STATUS:\n   Database: \(db)\n   Scope: Private\n   Container: \(container.containerIdentifier ?? "UNKNOWN")", level: "INFO")
    }
    
    private func checkTestRecord() {
        let container = CKContainer.default()
        let db = container.privateCloudDatabase
        
        Task {
            // Try to create and immediately delete a test record
            let testRecord = CKRecord(recordType: "DiagnosticsTest")
            testRecord["timestamp"] = Date().ISO8601Format()
            
            do {
                // Save test record
                LogManager.shared.log("🧪 TEST RECORD: Attempting to save test record...", level: "INFO")
                let savedRecord = try await db.save(testRecord)
                LogManager.shared.log("✅ TEST RECORD SAVE: Success!\n   Record ID: \(savedRecord.recordID.recordName)", level: "INFO")
                
                // Immediately fetch it back
                LogManager.shared.log("🧪 TEST RECORD: Attempting to fetch test record...", level: "INFO")
                let fetchedRecord = try await db.record(for: savedRecord.recordID)
                LogManager.shared.log("✅ TEST RECORD FETCH: Success!\n   Fetched: \(fetchedRecord.recordID.recordName)", level: "INFO")
                
                // Delete it
                try await db.deleteRecord(withID: savedRecord.recordID)
                LogManager.shared.log("✅ TEST RECORD CLEANUP: Deleted", level: "INFO")
                
            } catch {
                let nsError = error as NSError
                var errorMsg = "❌ TEST RECORD FAILED\n   Error: \(error.localizedDescription)\n   Code: \(nsError.code)"
                
                if nsError.code == 1 {
                    errorMsg += "\n   🔴 CRITICAL: Not authenticated to CloudKit"
                } else if nsError.code == 11 {
                    errorMsg += "\n   🔴 CRITICAL: iCloud account issue or no internet"
                } else if nsError.code == -1001 {
                    errorMsg += "\n   🔴 CRITICAL: Network request timeout - no internet or CloudKit unreachable"
                }
                
                LogManager.shared.log(errorMsg, level: "ERROR")
            }
        }
    }
}
