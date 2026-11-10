# Complete CloudKit Production Setup Guide

## Problem
After deploying to the App Store, the app fails with:
```
Network error: Error saving record <CKRecordID...> to server: 
Cannot create new type [RecordType] in production schema
```

## Root Cause
CloudKit maintains **separate schemas** for Development and Production. Your production environment has no schema defined. You must manually create all record types before users can save data.

---

## Quick Access
- [Prerequisites](#prerequisites)
- [Dashboard Setup](#dashboard-setup)
- [Record Types Needed](#record-types-needed)
- [Step-by-Step Instructions](#step-by-step-instructions)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

- ✅ Apple Developer Account
- ✅ Admin access to app in App Store Connect
- ✅ Access to CloudKit Dashboard (iCloud.developer.apple.com)
- ⏱ 30-45 minutes

---

## Dashboard Setup

### 1. Access CloudKit Dashboard

```
1. Navigate to https://iCloud.developer.apple.com
2. Sign in with Apple Developer credentials
3. Select your team
4. Select your app bundle ID
5. Select your CloudKit container
   (Usually: iCloud.com.<team-identifier>.<bundleID>)
```

### 2. CRITICAL: Switch to Production Environment

⚠️ **This is the most common mistake** - many developers forget to switch environments.

```
1. Look at the top-right corner of CloudKit Dashboard
2. Find the "Environment" dropdown (shows "Development" or "Production")
3. Click it and select "Production"
4. Verify the banner now shows "Production Environment"
```

---

## Record Types Needed

Your app uses these 8 CloudKit record types:

1. **Class** - Course information
2. **Flashcard** - Study flashcards
3. **Assignment** - Course assignments
4. **Note** - Study notes
5. **StudyGroup** - Collaborative study groups
6. **StudySession** - Group study sessions
7. **GroupMessage** - Messages in study groups
8. **User** - User profiles (if not using default)

---

## Step-by-Step Instructions

### Create Each Record Type

For each record type below:
1. Click **+ Record Type** button
2. Enter the exact name shown
3. Click **Create**
4. Add all fields listed
5. Save

---

## Record Type #1: Class

### Fields for Class Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `userId` | String | Yes | Yes | Owner of the class |
| 3 | `name` | String | Yes | Yes | Class name |
| 4 | `courseCode` | String | Yes | Yes | Course code (e.g., CS101) |
| 5 | `professor` | String | No | No | Instructor name |
| 6 | `location` | String | No | No | Class location |
| 7 | `schedule` | String | No | No | Schedule JSON |
| 8 | `createdAt` | Date | Yes | Yes | Creation time |
| 9 | `updatedAt` | Date | Yes | Yes | Last update time |

### Query Indexes for Class
- `userId` (single field)
- `userId` + `name` (composite)

---

## Record Type #2: Flashcard

### Fields for Flashcard Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `classId` | String | Yes | Yes | Associated class |
| 3 | `userId` | String | Yes | Yes | Card creator |
| 4 | `front` | String | No | Yes | Front of card (question) |
| 5 | `back` | String | No | Yes | Back of card (answer) |
| 6 | `noteIds` | String List | No | No | Related notes |
| 7 | `lastReviewedAt` | Date | No | No | Last review timestamp |
| 8 | `createdAt` | Date | Yes | Yes | Creation time |
| 9 | `updatedAt` | Date | Yes | Yes | Last update time |

### Query Indexes for Flashcard
- `classId` (single field)
- `userId` (single field)
- `classId` + `createdAt` (composite)

---

## Record Type #3: Assignment

### Fields for Assignment Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `classId` | String | Yes | Yes | Associated class |
| 3 | `title` | String | Yes | Yes | Assignment title |
| 4 | `description` | String | No | No | Full description |
| 5 | `dueDate` | Date | Yes | Yes | Due date/time |
| 6 | `weight` | String | No | No | Grade weight (JSON) |
| 7 | `pointsPossible` | Double | No | No | Maximum points |
| 8 | `createdAt` | Date | Yes | Yes | Creation time |
| 9 | `updatedAt` | Date | Yes | Yes | Last update time |

### Query Indexes for Assignment
- `classId` (single field)
- `dueDate` (single field)
- `classId` + `dueDate` (composite)

---

## Record Type #4: Note

### Fields for Note Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `classId` | String | Yes | Yes | Associated class |
| 3 | `userId` | String | Yes | Yes | Note creator |
| 4 | `title` | String | Yes | Yes | Note title |
| 5 | `content` | String | No | Yes | Note content |
| 6 | `tags` | String List | Yes | No | Topic tags |
| 7 | `isPinned` | Int | Yes | No | 1=pinned, 0=not |
| 8 | `createdAt` | Date | Yes | Yes | Creation time |
| 9 | `updatedAt` | Date | Yes | Yes | Last update time |

### Query Indexes for Note
- `classId` (single field)
- `userId` (single field)
- `isPinned` + `createdAt` (composite, reverse)

---

## Record Type #5: StudyGroup

### Fields for StudyGroup Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `name` | String | Yes | Yes | Group name |
| 3 | `classId` | String | Yes | Yes | Associated class |
| 4 | `collegeId` | String | Yes | Yes | Associated college |
| 5 | `description` | String | No | No | Group description |
| 6 | `createdBy` | String | Yes | Yes | Creator user ID |
| 7 | `memberIds` | String List | Yes | Yes | List of members |
| 8 | `maxMembers` | Int | No | No | Max group size |
| 9 | `isPublic` | Int | Yes | Yes | 1=public, 0=private |
| 10 | `createdAt` | String | Yes | Yes | ISO8601 date |
| 11 | `updatedAt` | String | Yes | Yes | ISO8601 date |

### Query Indexes for StudyGroup
- `collegeId` (single field)
- `classId` (single field)
- `isPublic` (single field)
- `collegeId` + `isPublic` (composite)
- `classId` + `isPublic` (composite)

---

## Record Type #6: StudySession

### Fields for StudySession Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `groupId` | String | Yes | Yes | Parent study group |
| 3 | `title` | String | Yes | Yes | Session title |
| 4 | `description` | String | No | No | Session description |
| 5 | `startTime` | String | Yes | Yes | ISO8601 start time |
| 6 | `endTime` | String | No | No | ISO8601 end time |
| 7 | `status` | String | Yes | Yes | scheduled/in-progress/completed |
| 8 | `attendeeIds` | String List | Yes | No | Attendee list |
| 9 | `createdAt` | String | Yes | Yes | ISO8601 date |
| 10 | `updatedAt` | String | Yes | Yes | ISO8601 date |

### Query Indexes for StudySession
- `groupId` (single field)
- `startTime` (single field)
- `status` (single field)
- `groupId` + `startTime` (composite)

---

## Record Type #7: GroupMessage

### Fields for GroupMessage Record Type

| # | Field Name | Type | Queryable | Required | Notes |
|---|-----------|------|-----------|----------|-------|
| 1 | `id` | String | Yes | Yes | UUID identifier |
| 2 | `groupId` | String | Yes | Yes | Parent study group |
| 3 | `userId` | String | Yes | Yes | Message sender |
| 4 | `content` | String | No | Yes | Message text |
| 5 | `attachmentUrls` | String List | No | No | Attachment URLs |
| 6 | `createdAt` | String | Yes | Yes | ISO8601 timestamp |
| 7 | `updatedAt` | String | Yes | Yes | ISO8601 timestamp |

### Query Indexes for GroupMessage
- `groupId` (single field)
- `createdAt` (single field)
- `groupId` + `createdAt` (composite, reverse)

---

## Complete Setup Checklist

### Environment & Access (5 min)
- [ ] Logged into iCloud.developer.apple.com
- [ ] Correct team selected
- [ ] Correct app bundle ID selected
- [ ] **Production environment selected** ⚠️

### Record Types (20 min)
- [ ] Class created with 9 fields
- [ ] Flashcard created with 9 fields
- [ ] Assignment created with 9 fields
- [ ] Note created with 9 fields
- [ ] StudyGroup created with 11 fields
- [ ] StudySession created with 10 fields
- [ ] GroupMessage created with 7 fields

### Indexes (10 min)
- [ ] Class indexes created
- [ ] Flashcard indexes created
- [ ] Assignment indexes created
- [ ] Note indexes created
- [ ] StudyGroup indexes created
- [ ] StudySession indexes created
- [ ] GroupMessage indexes created

### Deployment (5 min)
- [ ] All record types show "Ready" status
- [ ] All fields have correct types
- [ ] Wait 5-10 minutes for CloudKit propagation
- [ ] Test create group from production app

---

## How to Add Fields in CloudKit Dashboard

For each field in the tables above:

### Steps
1. Select the record type (e.g., "StudyGroup")
2. Click **+ Field** button
3. Enter Field Name (from table)
4. Select Field Type (from table)
5. Check "Queryable" if column shows "Yes"
6. Check "Required" if column shows "Yes"
7. Click **Save Field**
8. Repeat for next field

### Example: Adding "name" field to StudyGroup

```
1. Click + Field in StudyGroup record type
2. Name: name
3. Type: String (dropdown)
4. Check: ✓ Queryable
5. Check: ✓ Required
6. Click Save Field
```

---

## How to Create Indexes

Indexes improve query performance for commonly-used predicates.

### Steps
1. Click **Indexes** tab for the record type
2. Click **+ Index** button
3. Select field(s) to include
4. Click **Create**
5. Repeat for each index in the list

### Example: Creating collegeId index for StudyGroup

```
1. Select StudyGroup record type
2. Click Indexes tab
3. Click + Index
4. Select "collegeId" field
5. Click Create
```

### Example: Creating composite index for StudyGroup

```
1. Select StudyGroup record type
2. Click Indexes tab
3. Click + Index
4. Add field 1: "collegeId"
5. Add field 2: "isPublic"
6. Click Create
```

---

## Verification

After setup, verify in CloudKit Dashboard:

1. **Schema Tab**
   - All 7 record types listed
   - Each shows correct field count
   - Status shows "Ready"

2. **Each Record Type**
   - Click on each one
   - Verify all fields present
   - All fields have correct types
   - Required fields are marked

3. **Indexes Tab**
   - Indexes listed for queryable operations
   - Status shows "Ready"

---

## Testing

After setup and 10-minute wait:

### Test Creating a Study Group

1. Install latest production build on device
2. Sign in with iCloud account
3. Create a class
4. Try creating a study group
5. Should succeed without "Cannot create new type" error

### Test Query

1. Create a study group from app
2. In CloudKit Dashboard, click **Data** tab
3. Search for your StudyGroup record
4. Verify all fields are present

---

## Troubleshooting

### "Cannot create new type StudyGroup"
**Check:**
- ✅ In **Production** environment (not Development)
- ✅ StudyGroup record type exists
- ✅ All required fields added
- ✅ Waited 10 minutes for propagation
- ✅ App uses Production CloudKit container (not Development)

**Solution:**
```
1. Verify container ID in Xcode:
   - Project > Signing & Capabilities
   - Find "iCloud" section
   - Verify container is: iCloud.com.xxx.xxx
   
2. Double-check in CloudKit Dashboard:
   - Select correct container
   - Switch to Production environment
   - Verify record type exists
   
3. Wait 10-15 minutes
4. Delete app and reinstall from App Store
5. Try creating study group again
```

### Field Type Mismatch

**Error**: "Type mismatch" when saving

**Check:**
- String fields: Not Date, Double, Int
- Date fields: Not String (unless using ISO8601 format)
- Arrays: Marked as "String List" not individual Strings
- Numbers: Int not String

**Solution:**
```
1. Check field type in CloudKit Dashboard
2. Verify field type matches:
   - String fields: "String"
   - Dates: "Date" (or String for ISO8601)
   - Numbers: "Int" or "Double"
   - Arrays: "String List"
   
3. Recreate field with correct type if needed
4. Wait 5-10 minutes
5. Test again
```

### Query Returning No Results

**Check:**
- ✅ Field is marked "Queryable"
- ✅ Index created for field
- ✅ Data actually exists in CloudKit
- ✅ Query predicate matches field type

**Solution:**
```
1. In CloudKit Dashboard, click Data tab
2. Select your record type (e.g., StudyGroup)
3. Browse records to verify data exists
4. Check field values are populated
5. Create missing index:
   - Click Indexes tab
   - Click + Index
   - Select query field
   - Click Create
6. Wait 5 minutes for index to build
7. Query from app again
```

### Records Save But Queries Fail

**Cause:** Missing indexes

**Solution:**
```
1. Review all composite queries in code
2. Create corresponding indexes in CloudKit:
   - For "collegeId = X AND isPublic = 1"
   - Create composite index: [collegeId, isPublic]
   
3. Wait for "Ready" status
4. Test query again
```

### Still Getting Errors After Setup

**Try these steps:**

1. **Clear everything and restart:**
   ```
   App > Settings > [Your App] > Offload App > Delete App
   Reinstall from App Store
   Sign in again
   Try creating group
   ```

2. **Verify app uses Production container:**
   ```
   Xcode > Project Settings
   Signing & Capabilities
   iCloud section
   Verify container ID matches CloudKit Dashboard
   ```

3. **Check app build date:**
   ```
   Settings > [App] > About
   Compare to when you submitted to App Store
   Outdated builds may not use Production container
   ```

4. **Escalate to Apple Support:**
   ```
   If all else fails:
   - Contact Apple Developer Support
   - Provide error log from console
   - Include CloudKit Dashboard screenshots
   ```

---

## Timeline

| Phase | Time | Action |
|-------|------|--------|
| Setup | 30-45 min | Create all record types and indexes |
| Propagation | 10-15 min | CloudKit syncs to all regions |
| Testing | 5 min | Delete/reinstall app from App Store |
| Total | 45-65 min | Full resolution |

---

## Summary

Your app needs these 7 CloudKit record types in **Production**:

1. ✅ **Class** - 9 fields, 2 indexes
2. ✅ **Flashcard** - 9 fields, 3 indexes
3. ✅ **Assignment** - 9 fields, 3 indexes
4. ✅ **Note** - 9 fields, 3 indexes
5. ✅ **StudyGroup** - 11 fields, 5 indexes
6. ✅ **StudySession** - 10 fields, 4 indexes
7. ✅ **GroupMessage** - 7 fields, 3 indexes

**Key Reminders:**
- ⚠️ Use **Production** environment, NOT Development
- ⚠️ Match field names **exactly** (case-sensitive)
- ⚠️ Match field types exactly as specified
- ⚠️ Create all marked "Queryable" fields as queryable
- ⚠️ Create all marked "Required" fields as required
- ⏱ Wait 10-15 minutes after setup before testing

After completing this guide, your app should work perfectly in production!

---

## Questions?

### Common Questions

**Q: Can I test this in Development first?**
A: Yes! Follow this same guide but select "Development" environment instead. This won't affect Production users.

**Q: Do I need to recreate the Production database?**
A: No. CloudKit databases are per-environment and auto-created. You just need to define the schema.

**Q: How long does it take to work?**
A: 10-15 minutes after you create the last record type. CloudKit needs time to replicate schema changes globally.

**Q: Will existing users lose their data?**
A: No. If they have any data already saved, it won't be affected. But they can't create new records until schema is set up.

**Q: Can I delete and restart?**
A: Yes. You can delete all record types and start over, but this clears all Production data permanently.

**Q: What if I make a mistake?**
A: You can modify fields anytime without affecting existing data (unless you change data types). Just recreate the field with the correct type.

---

## Support

If you get stuck:

1. **Verify Production environment** (most common issue)
2. **Check field names are exact** (case-sensitive)
3. **Check field types match** the tables above
4. **Wait 10-15 minutes** for propagation
5. **Try delete/reinstall app** to clear cache
6. **Check CloudKit Dashboard Data tab** to see if records exist

Good luck! 🚀
