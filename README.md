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
- Master AI assistant interface foundation

## Technologies

- Flutter and Dart
- Shared Preferences for current local progress storage
- Firebase Authentication or an equivalent managed identity provider: planned, not connected
- Trusted backend and cloud database: planned, not connected

## Current project status

This project is under active development.

Implemented foundations include the Persian registration/login interface, the learning-start and placement-assessment screens, the 28-day lesson flow, daily and final exam rules, local progress storage, and role/security policy models.

Important limitations:

- Email/password, Google sign-in, password-reset email, and email-verification delivery are not connected to a real identity provider. The auth screen currently validates input locally and displays an explanatory message.
- The app routes an injected authenticated user to the learning-start screen; the default auth service is intentionally unconfigured, so real account sign-in is not yet available.
- Learning progress currently uses device-local storage; it is not synchronized across devices. A repository interface and restrictive Firestore rules baseline are present, but no cloud adapter or trusted write backend is connected.
- Owner/Admin policies and the 15-failed-attempt lock rule are domain models and documentation only. They are not enforced by a trusted backend.
- Audio-based listening, speech recognition, and AI-scored writing are not yet implemented.

See [the authentication backend contract](docs/AUTHENTICATION_BACKEND_CONTRACT.md) and [progress backend contract](docs/PROGRESS_BACKEND_CONTRACT.md) for production integration and security boundaries. Firestore client rules are in `firestore.rules` and intentionally deny client writes until trusted backend validation is implemented.

## Supported platforms

- Android
- iOS
- Web

## License

All rights reserved.
