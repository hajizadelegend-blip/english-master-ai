# English Master AI

Your Smart English Learning Companion

English Master AI is a Flutter-based English learning application designed to help learners improve their English skills from beginner to advanced levels.

## Learning levels

- A1 – Beginner
- A2 – Elementary
- B1 – Intermediate
- B2 – Upper Intermediate
- C1 – Advanced
- C2 – Proficient

## Learning features

- Vocabulary and grammar lessons
- Listening, speaking, reading, and writing practice
- Sentence building and reading comprehension
- 28-day learning path and daily tests
- Placement assessment foundation
- Learning progress and mistake tracking
- Master AI chat tutor (secure callable integration; Gemini secret and function deployment required)

## Technologies

- Flutter and Dart
- Shared Preferences for current local progress storage
- Firebase Authentication SDK and adapter foundation (project configuration still pending)
- Trusted backend and cloud database: planned, not connected

## Current project status

This project is under active development.

Implemented foundations include the Persian registration/login interface, the learning-start and placement-assessment screens, the 28-day lesson flow, daily and final exam rules, local progress storage, and role/security policy models.

Important limitations:

- A Firebase Auth adapter is implemented for email/password, native Google sign-in on Android/iOS and Firebase popup sign-in on Web, password-reset email, email verification, sign-out, and auth-state streaming. The Firebase SDK dependencies are declared, but the adapter is not active in the default app because project-specific Firebase configuration and platform setup have not yet been generated.
- The app routes an injected verified identity to the learning-start screen; the default auth service remains intentionally unconfigured, so real account sign-in is not yet available.

- Learning progress still uses device-local storage in the active screens. A Firebase callable repository adapter and authenticated Cloud Functions endpoints are implemented as a foundation. Server-side daily assessment retrieval and grading are implemented for all 28 daily question sets, with server-side score persistence. The 28-day level exam also has callable question retrieval, server-side objective grading and score persistence; writing currently receives its 20 points based on seven non-empty lines rather than language quality. Firebase project configuration is pending. The dashboard can now inject the cloud progress repository into lesson completion, and exposes an explicit `useCloudAssessment: true` option for server-graded daily tests when a cloud repository factory is supplied. Both remain opt-in; the default app continues to use local storage until Firebase is configured and deployed.
- Owner/Admin policies and the 15-failed-attempt lock rule are domain models and documentation only. They are not enforced by a trusted backend.
- Listening, vocabulary and speaking lessons now have device/browser text-to-speech playback. Speaking capture uses speech-to-text only; it does not yet provide phoneme-level pronunciation scoring.
- Writing accepts learner-entered sentences, performs a basic completion check, and has a secure Gemini-backed AI feedback action. It requires the same server secret and deployment described below.
- Master AI uses a Firebase callable backed by Gemini. Before it can answer, configure `GEMINI_API_KEY` in Firebase Secret Manager and deploy the callable. From the project root, run `firebase functions:secrets:set GEMINI_API_KEY`, then `firebase deploy --only functions:askMasterAI,functions:reviewEnglishWriting`. Never put the provider key in Flutter code or commit it.
- Lesson audio speed and dark-mode preferences are saved on the device.

See [the authentication backend contract](docs/AUTHENTICATION_BACKEND_CONTRACT.md), [Firebase setup guide](docs/FIREBASE_SETUP.md), and [progress backend contract](docs/PROGRESS_BACKEND_CONTRACT.md) for setup steps and production security boundaries. Firestore client rules are in `firestore.rules` and intentionally deny client writes until trusted backend validation is implemented.

## Supported platforms

- Android
- iOS
- Web

## License

All rights reserved.
