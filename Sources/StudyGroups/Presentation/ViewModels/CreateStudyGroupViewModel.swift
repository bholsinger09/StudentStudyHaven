import CloudKit
import Combine
import Core
import Foundation
import iCloudIntegration

/// ViewModel for creating a new Study Group
@MainActor
public final class CreateStudyGroupViewModel: ObservableObject {
    @Published public var name: String = ""
    @Published public var description: String = ""
    @Published public var selectedClassId: String = ""
    @Published public var maxMembers: String = ""
    @Published public var isPublic: Bool = true
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?
    
    private let createStudyGroupUseCase: CreateStudyGroupUseCase
    private let studyGroupRepository: StudyGroupRepositoryProtocol
    private let userId: String
    private let collegeId: String
    
    public var onGroupCreated: ((StudyGroup) -> Void)?
    public var onRefreshNeeded: (() async -> Void)?
    
    public init(
        createStudyGroupUseCase: CreateStudyGroupUseCase,
        studyGroupRepository: StudyGroupRepositoryProtocol,
        userId: String,
        collegeId: String
    ) {
        self.createStudyGroupUseCase = createStudyGroupUseCase
        self.studyGroupRepository = studyGroupRepository
        self.userId = userId
        self.collegeId = collegeId
    }
    
    public var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !selectedClassId.isEmpty
    }
    
    public func createGroup() async -> Bool {
        guard isValid else {
            errorMessage = "Please fill in all required fields"
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let maxMembersInt = maxMembers.isEmpty ? nil : Int(maxMembers)
            
            // Log to file system for TestFlight debugging
            LogManager.shared.logGroupCreationStart(
                name: name,
                classId: selectedClassId,
                userId: userId
            )
            
            let group = try await createStudyGroupUseCase.execute(
                name: name,
                classId: selectedClassId,
                collegeId: collegeId,
                description: description.isEmpty ? nil : description,
                createdBy: userId,
                maxMembers: maxMembersInt,
                isPublic: isPublic
            )
            
            LogManager.shared.logStudyGroupModel(
                group.name,
                id: group.id,
                memberIds: group.memberIds
            )
            
            #if DEBUG
            print("✅ CreateStudyGroupViewModel: Group created - \(group.name) (ID: \(group.id))")
            #endif
            LogManager.shared.log("✅ CreateStudyGroupViewModel: Group object created successfully (ID: \(group.id))", level: "INFO")
            
            // VERIFY: Try to fetch the record back immediately to confirm it was saved
            do {
                LogManager.shared.log("🔍 VERIFY: Attempting to fetch saved record by ID: \(group.id)", level: "INFO")
                let recordID = CKRecord.ID(recordName: group.id)
                let _ = try await CloudKitManager.shared.fetchRecord(withID: recordID)
                LogManager.shared.log("✅ VERIFY: Record fetch successful - record EXISTS in CloudKit!", level: "INFO")
            } catch {
                LogManager.shared.log("❌ VERIFY: Record fetch FAILED - record does NOT exist in CloudKit!\n   Error: \(error.localizedDescription)", level: "ERROR")
            }
            
            // Wait a brief moment for CloudKit to sync
            try await Task.sleep(for: .milliseconds(500))
            #if DEBUG
            print("✅ CreateStudyGroupViewModel: Waited for CloudKit sync")
            #endif
            
            // Refresh the groups list so observers get the new group
            do {
                LogManager.shared.logRefreshStart(userId: userId)
                let refreshedGroups = try await studyGroupRepository.getStudyGroups(for: userId)
                #if DEBUG
                print("✅ CreateStudyGroupViewModel: Groups refreshed from repository (\(refreshedGroups.count) groups)")
                #endif
                LogManager.shared.logRefreshSuccess(count: refreshedGroups.count)
            } catch {
                #if DEBUG
                print("⚠️ CreateStudyGroupViewModel: Failed to refresh groups - \(error)")
                #endif
                LogManager.shared.logRefreshError(error.localizedDescription)
                // Continue anyway - don't fail
            }
            
            // Trigger refresh in parent view model (this will load groups again)
            if let onRefreshNeeded = onRefreshNeeded {
                await onRefreshNeeded()
                #if DEBUG
                print("✅ CreateStudyGroupViewModel: Refresh callback executed")
                #endif
            }
            
            LogManager.shared.logGroupCreationComplete(groupId: group.id)
            
            onGroupCreated?(group)
            isLoading = false
            return true
        } catch let error as AppError {
            print("❌ CreateStudyGroupViewModel: AppError - \(error.localizedDescription)")
            LogManager.shared.logGroupCreationFailed(error.localizedDescription)
            errorMessage = error.localizedDescription
            isLoading = false
            return false
        } catch let error as NSError {
            print("❌ CreateStudyGroupViewModel: NSError - Domain: \(error.domain), Code: \(error.code)")
            print("   Description: \(error.localizedDescription)")
            LogManager.shared.logGroupCreationFailed("NSError - Domain: \(error.domain), Code: \(error.code), \(error.localizedDescription)")
            
            // Provide specific error messages for CloudKit errors
            if error.domain == "CKErrorDomain" {
                if error.code == 1 { // CKError.notAuthenticated
                    errorMessage = "❌ Not signed into iCloud. Please sign in in Settings."
                    print("   CRITICAL: User is not signed into iCloud!")
                } else if error.code == 9 {
                    errorMessage = "❌ iCloud authentication required. Check Settings."
                    print("   CRITICAL: iCloud authentication required!")
                } else if error.code == 25 { // CKError.requestRateLimited
                    errorMessage = "Too many requests. Please try again later"
                } else {
                    errorMessage = "CloudKit error (\(error.code)): \(error.localizedDescription)"
                }
            } else {
                errorMessage = error.localizedDescription
            }
            isLoading = false
            return false
        } catch {
            print("❌ CreateStudyGroupViewModel: Unknown error - \(error)")
            errorMessage = "Failed to create study group: \(error)"
            isLoading = false
            return false
        }
    }
    
    public func reset() {
        name = ""
        description = ""
        selectedClassId = ""
        maxMembers = ""
        isPublic = true
        errorMessage = nil
    }
}
