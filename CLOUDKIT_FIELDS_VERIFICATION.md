# CloudKit StudyGroup Fields Verification

## Your Code Writes These Fields

When creating a StudyGroup, your app writes:

### Required Fields (Always Written)
```
1. id          → String
2. name        → String
3. classId     → String
4. collegeId   → String
5. createdBy   → String
6. isPublic    → Int/NSNumber (1 or 0)
7. memberIds   → String List (array)
8. createdAt   → String (ISO8601 format)
9. updatedAt   → String (ISO8601 format)
```

### Optional Fields (Only If Provided)
```
10. description → String (optional)
11. maxMembers  → Int/NSNumber (optional)
```

## Production Schema Checklist

✅ = Field exists in production schema
❌ = Field missing in production schema

Go to CloudKit Dashboard > Schema > StudyGroup and verify:

- [ ] ✅ id (String)
- [ ] ✅ name (String)
- [ ] ✅ classId (String)
- [ ] ✅ collegeId (String)
- [ ] ✅ createdBy (String)
- [ ] ✅ isPublic (Int)
- [ ] ✅ memberIds (String List)
- [ ] ✅ createdAt (String)
- [ ] ✅ updatedAt (String)
- [ ] ❓ description (String) ← **LIKELY MISSING**
- [ ] ❓ maxMembers (Int) ← **POSSIBLY MISSING**

## Quick Fix

If `description` is missing:

1. CloudKit Dashboard > Schema > StudyGroup
2. Click **+ Field**
3. Name: `description`
4. Type: `String`
5. Queryable: ☐ (uncheck)
6. Required: ☐ (uncheck)
7. Save
8. Wait 5 min
9. Done!

If `maxMembers` is also missing:

1. Click **+ Field**
2. Name: `maxMembers`
3. Type: `Int`
4. Queryable: ☐ (uncheck)
5. Required: ☐ (uncheck)
6. Save
7. Wait 5 min
8. Done!

## Error Explanation

Your error message says:
```
Cannot create new type StudyGroup in production schema
```

This is misleading. It really means:
```
Cannot write field [description or maxMembers] to type StudyGroup
because the field doesn't exist in the schema
```

CloudKit can't auto-create fields in production schema - they must be manually defined.

## Testing After Fix

1. Add the missing field(s)
2. Wait 5-10 minutes
3. Reinstall app from App Store (clears cache)
4. Try creating study group with description
5. Should work! ✅

---

**Summary:** Add `description` and `maxMembers` fields to StudyGroup in production CloudKit schema if missing.
