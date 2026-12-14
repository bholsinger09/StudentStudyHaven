# App Review access

Use App Store Connect’s App Review Information section to provide the existing sample account’s email and password privately. Do not paste credentials into this file or public metadata. The account is defined in the initializer in Sources/Authentication/Data/MockAuthRepositoryImpl.swift. Its credentials are bundled with the client and must never be reused for a real account.

## Suggested review notes

On the welcome screen, choose Sign In, enter the supplied email and password, then tap Login. Skip or complete onboarding. The sample account works without signing into iCloud. In Home, open the Biology report to edit project steps. In Classes, open Biology to add and sort assignments. Notes, Flashcards, Grades, and Study Groups contain sample content. Use Sign Out to end the session.

Sample academic records are local to this session and reset on sign-out or app restart. Personal iCloud synchronization and collaboration between devices require separate testing. The Sign in with Apple option uses the system authorization sheet.

## Before submission

- Verify the credentials in the signed build on a physical device. Test the same build with Sign in with Apple and confirm the account can access its private data.
- Provide an active test environment and instructions for any account-only features that the sample does not exercise. Local groups cannot demonstrate communication between two real accounts.
- Resolve temporary email registration and incomplete account deletion before submission.
- Verify all required CloudKit record types and indexes in Production and check that review notes match the shipped experience.

See [Apple’s App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) sections 2.1 and 5.1.1(v).
