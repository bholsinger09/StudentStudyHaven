# Remaining CloudKit Development setup

Use the Development environment of `iCloud.com.bholsinger.studentstudyhaven`. Under Schema → Record Types, create missing types or compare existing fields before editing. Check spelling, capitalization and list types. Keep system fields. If a field already has a different type, pause and check compatibility before deploying.

| Record type | String | String List | Date/Time | Int(64) | Bytes |
| --- | --- | --- | --- | --- | --- |
| Note | id, classId, userId, title, content, linkedNotesIds, tags | — | createdAt, updatedAt | — | — |
| Flashcard | id, classId, userId, front, back | noteIds | createdAt, updatedAt, lastReviewedAt | — | reviewData |
| StudySession | id, studeyGroupId, title, description, createdBy, status, location, meetingLink | attendeeIds | scheduledAt, createdAt, updatedAt | durationMinutes, isVirtual, maxAttendees | — |
| GroupMessage | id, studyGroupId, senderId, senderName, content, messageType | — | timestamp, editedAt | isEdited | — |

The deployed Note fields `linkedNotesIds` and `tags` are strings containing JSON arrays. An empty list appears as `[]`. Keep their existing indexes.

StudySession and GroupMessage use native Date/Time fields. Leave the existing StudyGroup fields unchanged. The StudySession type is for group meetings. The personal focus timer remains local.

## Queryable indexes

Under Schema → Indexes, add a QUERYABLE index for each listed field. Select the built-in recordName for console browsing. Do not create a custom field with that name.

| Type | Fields |
| --- | --- |
| Note | recordName, id, classId |
| Flashcard | recordName, id, classId |
| StudySession | recordName, id, studeyGroupId, attendeeIds |
| GroupMessage | recordName, id, studyGroupId |

## Development checks

Use the signed development app and the same iCloud account in Records → Private Database → _defaultZone. Reopen the app after each edit and compare with the saved record.

1. From the main notes tab, save two Biology notes. Edit a title and link one note to the other. Verify the edited title and linkedNotesIds. Remove the link and check that it clears.
2. Create and review a flashcard. Check lastReviewedAt and reviewData after a review that sets both values. Older cards may have neither.
3. Use a regular signed-in account. Demo sessions stay in memory. In Study Groups → My Groups, open a group you belong to. Under Sessions → Schedule Session, save a future meeting. In StudySession, check scheduledAt, durationMinutes, location and attendeeIds. Confirm the creator is included.
4. In Chat, send a test message. Check GroupMessage for its content and timestamp. StudySession.studeyGroupId (production spelling) and GroupMessage.studyGroupId should both match the selected group ID. Reopen the app and verify both entries persist. Check that a different group shows neither entry.

These repositories read and write the private database. A single-account check cannot establish that other participants can see a meeting or conversation. Verify a separate sharing design and test with two accounts before releasing collaborative features. Review all pending schema changes before production deployment.
