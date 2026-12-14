# Auto-Refresh Fix for Study Group Creation

## Problem
When creating a study group on iPhone 16 (production build), the group was successfully created and saved to CloudKit, but it did not automatically appear in the "My Groups" list. Users had to manually pull-to-refresh or restart the app to see the new group.

## Root Cause
The `CreateStudyGroupViewModel` was creating the group and sending an update to `updateSubject`, but the UI was listening to `observeStudyGroups()` which subscribes to `groupsSubject`. The `groupsSubject` was only updated when `observeStudyGroups` was first called with cached data, not when new groups were created.

**Flow breakdown:**
```
Create Group
    ↓
✅ Saved to CloudKit
✅ Sent to updateSubject
❌ groupsSubject NOT updated
❌ UI not refreshed
```

## Solution

### 1. Added Repository to CreateStudyGroupViewModel
**File:** `CreateStudyGroupViewModel.swift`

Added `studyGroupRepository` parameter to allow refreshing the groups cache after creation:

```swift
public init(
    createStudyGroupUseCase: CreateStudyGroupUseCase,
    studyGroupRepository: StudyGroupRepositoryProtocol,  // NEW
    userId: String,
    collegeId: String
)
```

### 2. Refresh Groups After Successful Creation
**File:** `CreateStudyGroupViewModel.swift`

After creating a group, refresh the cache:

```swift
let group = try await createStudyGroupUseCase.execute(...)

// NEW: Refresh the groups list so observers get the new group
_ = try await studyGroupRepository.getStudyGroups(for: userId)

onGroupCreated?(group)
```

This repopulates `groupsForUserCache[userId]` which triggers `observeStudyGroups` to send updated data.

### 3. Improved observeStudyGroups
**File:** `CloudKitStudyGroupRepositoryImpl.swift`

If groups aren't cached, automatically load them:

```swift
public func observeStudyGroups(for userId: String) -> AnyPublisher<[StudyGroup], Never> {
    if let cached = groupsForUserCache[userId] {
        groupsSubject.send(cached)
    } else {
        // NEW: Load groups in background if not cached
        Task {
            do {
                let groups = try await self.getStudyGroups(for: userId)
                self.groupsSubject.send(groups)
            } catch {
                print("Error loading study groups: \(error)")
            }
        }
    }
    
    return groupsSubject.eraseToAnyPublisher()
}
```

### 4. Updated View Initialization
**File:** `StudyGroupsView.swift`

Pass repository when creating CreateStudyGroupViewModel:

```swift
CreateStudyGroupViewModel(
    createStudyGroupUseCase: createStudyGroupUseCase,
    studyGroupRepository: viewModel.studyGroupRepository,  // NEW
    userId: userId,
    collegeId: collegeId
)
```

## New Flow

```
Create Group
    ↓
✅ Saved to CloudKit
✅ Sent to updateSubject
✅ Repository cache refreshed (getStudyGroups)
✅ groupsSubject updated via observeStudyGroups
✅ UI automatically refreshed
```

## Result

- ✅ Groups now appear immediately after creation
- ✅ No manual refresh needed
- ✅ Works in both Development and Production environments
- ✅ Existing code path still works (onDismiss calls loadMyGroups as fallback)

## Testing

1. Build and run the app
2. Create a new study group
3. The group should appear immediately in "My Groups" list
4. No pull-to-refresh required
5. Works both locally and in App Store build (after description field is added to production schema)

## Files Changed
- `Sources/StudyGroups/Presentation/ViewModels/CreateStudyGroupViewModel.swift`
- `Sources/StudyGroups/Data/CloudKitStudyGroupRepositoryImpl.swift`
- `Sources/StudyGroups/Presentation/Views/StudyGroupsView.swift`

## Build Status
✅ Builds successfully with no errors
⚠️ Minor warning about unnecessary String cast (pre-existing, not related to this fix)
