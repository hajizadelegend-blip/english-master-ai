# Firebase project setup for English Master AI

This guide explains how to configure and activate the Firebase Authentication adapter already implemented in the repository. The default application remains intentionally unconfigured until the real Firebase project and platform settings are supplied.

## 1. Create and register the project

1. Open the Firebase Console and create a project dedicated to English Master AI.
2. Register each platform that will actually be shipped (Android, iOS, and/or Web).
3. Use the exact Android application ID / iOS bundle ID from the Flutter project when registering those apps.
4. Download the platform client configuration files from Firebase:
   - Android: `google-services.json`
   - iOS: `GoogleService-Info.plist`
5. Add the files only to their matching platform directories and follow the current FlutterFire setup instructions. Do not rename the files or paste their contents into public issues.

## 2. Enable sign-in providers

In Firebase Console → Authentication → Sign-in method:
- Enable Email/Password.
- Enable Google.
- Configure the required authorized domains and platform OAuth client IDs.
- For Android Google sign-in, register the signing certificate SHA-1 and SHA-256 fingerprints for the relevant build variants.
- For iOS, verify the reversed client ID URL scheme is configured as required by the current FlutterFire instructions.

## 3. Flutter SDK and adapter status

The repository now declares `firebase_core`, `firebase_auth`, and `google_sign_in` in `pubspec.yaml` and includes `FirebaseAuthService` in `lib/services/firebase_auth_service.dart`. The adapter implements email/password registration and sign-in, Google sign-in using the native `google_sign_in` SDK on Android/iOS and Firebase popup on Web, verification email, password-reset email, sign-out, current-user snapshots, and auth-state streaming. It maps Firebase's immutable UID to `AuthenticatedUser.uid`.

The application still defaults to `UnconfiguredAuthService` in `lib/main.dart`. This is intentional: there is no real project configuration in the repository, so Firebase is not initialized and account creation/login are not active in the default build.

After registering the real project/platforms and generating the configuration above, initialize Firebase before `runApp` and inject the adapter. The following is the activation pattern; do not commit it until `firebase_options.dart` exists and the target platforms have been chosen:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(EnglishMasterAI(
    authService: FirebaseAuthService(FirebaseAuth.instance),
  ));
}
```

The adapter returns provider errors to the existing UI, which currently displays safe generic messages. Google sign-in requires Google provider activation and valid platform OAuth configuration. On Android/iOS the adapter obtains a Google ID token with `google_sign_in` and exchanges it for a Firebase credential; on Web it uses Firebase's popup flow. Verify the Google provider flow on each selected target platform before release.

## 4. Trusted backend requirements

Firebase client sign-in alone does not implement the app's full security requirements. A trusted backend must verify ID tokens and enforce roles, Owner identity, the 15-failure lockout, alerts, subscriptions, and database access rules. The Owner identity configured in the product requirements is `hajizadelegend@gmail.com`; it must be checked only after token verification on the server.

Never commit or send in chat:
- service-account JSON private keys;
- OAuth client secrets;
- signing keystores or passwords;
- Firebase Admin credentials;
- account passwords, recovery codes, or one-time verification codes.

Client configuration files are not equivalent to server secrets, but should still be handled carefully and committed only when appropriate for the repository's deployment model.

## 5. Firestore rules baseline

The repository now includes `firestore.rules`, a `firebase.json` Firestore emulator configuration, and a Node-based rules test suite in `test/firestore.rules.test.js`. The rules are deliberately restrictive:

- A signed-in user can read only their own user profile and progress documents.
- Client writes to profiles and progress are denied.
- All other paths are denied by default.
- Trusted backend functions using the Firebase Admin SDK must validate and write progress after verifying the caller identity. Admin SDK access bypasses Firestore Security Rules, so backend authorization is mandatory.

Install the test tooling with `npm install`, then run `npm run test:rules` to execute the rules suite against the Firestore emulator. The current suite checks signed-out access, cross-user reads, own-user reads, denied client writes, and default-deny behavior. After creating the Firebase project and selecting it locally, review the rules and deploy them with `firebase deploy --only firestore:rules`. Trusted backend function behavior still needs separate integration tests because Admin SDK access bypasses Firestore Security Rules. Do not loosen client write rules merely to make the UI appear connected.

## 6. Trusted callable-functions scaffold

The repository includes a TypeScript Cloud Functions scaffold in `functions/src/index.ts`:

- `getMyProgress` requires callable authentication and derives the UID from the verified request context.
- `markMyActivityComplete` accepts only the six known activity IDs and days 1–28, and checks previous-day progression in a Firestore transaction. Completion is currently self-reported and is not independent proof of learning.
- `getDailyAssessment` returns public question fields only after the six daily activities are marked complete.
- `submitDailyTest` validates the complete answer set, grades against server-held answer keys, and stores the score/pass result in a transaction.
- `getFinalExam` requires all 28 daily tests to have passed and returns five objective questions without answer keys.
- `submitFinalExam` grades the five objective answers on the server and awards the writing component based on seven non-empty lines. It does not evaluate writing quality.

Build and run the backend unit tests locally:

```bash
cd functions
npm install
npm test
```

Deploy only after configuring and reviewing the actual Firebase project and backend authorization:

```bash
firebase deploy --only functions
```

These callable functions are implemented but have not been deployed or integration-tested against a configured Firebase project/emulator. Do not describe them as active production services until deployment and integration checks are complete.

## 7. What remains before Firebase can be activated

- Confirm which of Android, iOS, and Web will be shipped and register the exact app identifiers.
- Generate `firebase_options.dart` and platform configuration from the actual Firebase project.
- Initialize Firebase in `main.dart` and inject `FirebaseAuthService`; retain the unconfigured default until this is done.
- Run `flutter pub get`, `flutter analyze`, and `flutter test` in a Flutter-enabled environment.
- Verify email verification, password reset, Google sign-in, session restore, and sign-out using Firebase Auth Emulator or dedicated test accounts on every target platform.
- Choose and implement the trusted backend/runtime for ID-token verification and security enforcement.
- Run the Firestore emulator suite and Flutter analyzer/tests in CI or a local development environment; the repository changes have not yet been executed in this session.

Until project configuration and emulator/platform tests are complete, the default auth service deliberately fails closed and no real account can be created through the default app.


## Email verification gate

For email/password accounts, enable the provider's email verification flow. The Flutter auth contract exposes `sendEmailVerification()`; the registration/login screen requests verification for an unverified account and signs out the pending session. The app router also rejects provider snapshots and auth-state events where `emailVerified` is false. A real Firebase adapter must map Firebase's verified-email state from the provider user object and must never accept a client-supplied verification flag.


## Flutter callable progress adapter

The Flutter client includes `FirebaseCallableProgressRepository` in
`lib/services/firebase_callable_progress_repository.dart`. It uses the
Firebase Functions SDK and authenticated callable context to read progress
and submit activity-completion requests. Its repository score-write methods
intentionally throw because authoritative scoring is performed by the
assessment callables, not by client-provided scores.

The dashboard can inject this repository into lesson completion and exposes
an opt-in cloud assessment mode. In that mode, the daily-test and final-exam
screens call the server question/grading endpoints and validate public
question payloads with the shared parser in
`lib/services/public_assessment_payload.dart`. Cloud mode is not enabled by
the default app: Firebase project initialization and platform configuration
remain pending, and the cloud callable path has not yet been integration-tested.
Do not mix local and cloud progress stores in a production release without
defining migration, cache, logout, and synchronization behavior.
