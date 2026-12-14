# CloudKit Production Schema Fix

## Problem
After deploying to the App Store, creating a study group fails with:
```
Network error: Error saving record <CKRecordID...> to server: 
Cannot create new type StudyGroup in production schema
```

## Root Cause
CloudKit maintains separate schemas for Development and Production environments. Your production environment doesn't have the `StudyGroup` record type defined. The schema must be manually created in the production environment before the app can save records.

## Solution: Create Production Schema

### Prerequisites
- Apple Developer account with access to the app
- Admin access to CloudKit Dashboard

### Step-by-Step Instructions

#### 1. Access CloudKit Dashboard
- Navigate to [iCloud.developer.apple.com](https://icloud.developer.apple.com)
- Sign in with your Apple Developer account
- Select your app bundle ID
- Select your CloudKit container (usually: `iCloud.com.yourcompany.appname`)

#### 2. Switch to Production Environment
- In the CloudKit Dashboard, find the **Environment** selector (top right)
- Select **Production** (NOT Development)
- ⚠️ This is critical - many developers forget this step

#### 3. Create StudyGroup Record Type
- Click **Schema** in the left sidebar
- Click the **+ Record Type** button
- Enter the name: `StudyGroup`
- Click **Create**

#### 4. Add Fields to StudyGroup

The StudyGroup model has these fields:

```swift
public struct StudyGroup {
    public let id: String                    // UUID
    public var name: String                  // Group name
    public var classId: String               // Associated class
    public var collegeId: String             // Associated college
    public var description: String?          // Optional description
    public var createdBy: String             // Creator user ID
    public var memberIds: [String]           // List of member IDs
    public var maxMembers: Int?              // Optional max size
    public var isPublic: Bool                // Public/private flag
    public var createdAt: Date               // Creation timestamp
    public var updatedAt: Date               // Last update timestamp
}
```

Create these fields in the CloudKit Dashboard:

| # | Field Name | Field Type | Queryable | Required | Notes |
|---|-----------|-----------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | Record identifier |
| 2 | `name` | String | Yes | Yes | Group name |
| 3 | `classId` | String | Yes | Yes | For querying by class |
| 4 | `collegeId` | String | Yes | Yes | For querying by college |
| 5 | `description` | String | No | No | Optional group description |
| 6 | `createdBy` | String | Yes | Yes | Creator's user ID |
| 7 | `memberIds` | String List | Yes | Yes | Array of member IDs |
| 8 | `maxMembers` | Int | No | No | Optional max members |
| 9 | `isPublic` | Int | Yes | Yes | 1 for public, 0 for private |
| 10 | `createdAt` | String | Yes | Yes | ISO8601 formatted date |
| 11 | `updatedAt` | String | Yes | Yes | ISO8601 formatted date |

**Adding fields steps:**
1. For each field above, click **+ Field**
2. Enter the field name (exactly as shown)
3. Select field type from dropdown
4. Check/uncheck "Queryable" as indicated
5. Check/uncheck "Required" as indicated
6. Click **Save**

#### 5. (Optional) Create Indexes for Performance

For better query performance, create indexes for commonly-used queries:

1. Click the **Indexes** tab
2. Click **+ Index** for each:

**Index 1: collegeId**
- Field: `collegeId`
- Click **Create**

**Index 2: classId**
- Field: `classId`
- Click **Create**

**Index 3: isPublic & collegeId (composite)**
- Fields: `isPublic`, `collegeId` (in order)
- Click **Create**

#### 6. Save and Deploy

- All changes should auto-save
- Deployment can take a few minutes
- Wait for status to show "Ready" or "Deployed"

#### 7. Test in Production App

1. Download the latest production version from the App Store
2. Try creating a study group again
3. It should now work!

---

## If Issues Persist

### Verify Schema
1. Double-check you're in the **Production** environment
2. Verify all field names match exactly (case-sensitive)
3. Ensure data types match the table above

### Clear App Cache (User Side)
Users can try:
1. Close the app completely
2. Delete app data: Settings → [App Name] → Offload App → Delete App
3. Reinstall from App Store
4. Sign in again and try creating a group

### Alternative: Deploy New Version with Schema Migration
If manual schema creation doesn't work, you can add automatic schema creation code:

```swift
// In CloudKitManager.swift - add this after initialization
func ensureProductionSchema() async throws {
    // This checks if schema exists and attempts recovery
    try await initializeSchemaIfNeeded()
}

private func initializeSchemaIfNeeded() async throws {
    // Attempt to save a dummy record to trigger schema creation
    let testRecord = CKRecord(recordType: "SchemaTest")
    testRecord["test"] = "initialized"
    
    do {
        try await privateDatabase.save(testRecord)
        try await privateDatabase.deleteRecord(withID: testRecord.recordID)
        print("✅ Schema check passed")
    } catch {
        print("⚠️  Schema may not be initialized")
    }
}
```

Then call it during app initialization:
```swift
try? await cloudKitManager.ensureProductionSchema()
```

---

## Troubleshooting

### "Cannot create new type StudyGroup in production schema"
- ✅ You're in the **Production** environment (not Development)
- ✅ `StudyGroup` record type is created
- ✅ All required fields exist with correct names/types
- ✅ Allow 5-10 minutes for propagation

### Fields Don't Appear
- Verify the exact field names (case-sensitive)
- Check field types match the table
- Try refreshing the CloudKit Dashboard

### Queries Still Failing
- Ensure queryable fields are marked as such
- Wait for "Ready" status in CloudKit Dashboard
- Clear app cache and reinstall

---

## Summary

| Step | Action | Time |
|------|--------|------|
| 1 | Access CloudKit Dashboard | 2 min |
| 2 | Switch to Production | 1 min |
| 3 | Create StudyGroup type | 2 min |
| 4 | Add 11 fields | 10 min |
| 5 | (Optional) Create indexes | 5 min |
| 6 | Wait for deployment | 5 min |
| **Total** | | **~20 minutes** |

After completing these steps, users should be able to create study groups without errors!
