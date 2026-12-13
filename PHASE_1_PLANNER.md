# Academic planner

Choose an education level during onboarding or in Home under My education. The choice is saved per account on this device. College exploration is still available there.

Add classes and weekly meeting times in Classes. Create an assignment with a due date and time. Home lists open work in deadline order. Calendar shows classes and all assignments for the selected day, including submitted work. Tap an assignment to edit its status, project checklist or device reminder. Completed means the work is ready to turn in. Submitted and excused items leave the open list. Entering a score marks work graded. Unscored submissions do not lower the current grade.

Daily focus uses 25-minute sessions and 5-minute breaks, with a 15-minute break after four focus intervals. Skipping advances the cycle without adding minutes. The daily goal counts full focus intervals on their local completion day. The timer catches up after suspension while the app remains in memory. Force quitting ends the active interval. Goal and reminder settings are device-local.

## Before distributing a signed build

- Enable the App Group `group.com.bholsinger.studentstudyhaven` for both the iOS app and `com.bholsinger.studentstudyhaven.widget`. Refresh signing profiles if managed signing doesn't update them. Only the day, goal and completed minutes are shared with the widget.
- In the existing iCloud container, verify that the private database record type `Assignment` has an optional **Bytes** field named `workPlan`. Deploy the schema change to production before releasing. Existing records without this field remain readable.

## Signed-device checks

1. Create a class that meets today and two assignments. Verify the agenda, calendar and ordering. Set a reminder several minutes ahead, background the app and check delivery.
2. Add checklist steps, close and reopen the app, then verify the steps on a second device with the same account. Mark an ungraded item submitted. Check that it leaves Today, remains on Calendar and has no effect on the current grade.
3. Start a focus session, visit Calendar and return. Pause, resume, background and reopen after the deadline. Check that the goal and small or medium Daily focus widget gain 25 minutes only once. Skip a break and verify no extra minutes appear.
4. Sign out and verify that the widget clears and pending assignment reminders are removed.
