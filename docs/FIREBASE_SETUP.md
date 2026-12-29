# Firebase project setup for English Master AI

This guide prepares the project for a real authentication adapter. It does not claim that Firebase is connected.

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

## 3. Configure the Flutter application

Use the official FlutterFire CLI to generate `firebase_options.dart` for the registered platforms. Keep environment-specific configuration out of committed source where the deployment workflow requires it. Add the maintained FlutterFire packages only after confirming the target platforms and supported SDK versions.

The app still needs a concrete `AuthService` implementation that:
- calls Firebase Auth for email/password registration and sign-in;
- sends password-reset requests through Firebase Auth's provider-managed reset email flow;
- uses the Google sign-in SDK and Firebase credential exchange;
- maps Firebase's immutable UID to `AuthenticatedUser.uid`;
- exposes auth-state changes so the app can restore and end sessions;
- translates provider errors into safe user-facing messages;
- never assigns Owner/Admin roles from client-side email comparisons.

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

The repository now includes `firestore.rules` and a `firebase.json` pointer for Firebase CLI deployment. The rules are deliberately restrictive:

- A signed-in user can read only their own user profile and progress documents.
- Client writes to profiles and progress are denied.
- All other paths are denied by default.
- Trusted backend functions using the Firebase Admin SDK must validate and write progress after verifying the caller identity. Admin SDK access bypasses Firestore Security Rules, so backend authorization is mandatory.

After creating the Firebase project and selecting it locally, review the rules and deploy them with `firebase deploy --only firestore:rules`. Before production, add Firebase Emulator Suite tests for signed-out access, cross-user reads, denied client writes, and authorized backend function behavior. Do not loosen client write rules merely to make the UI appear connected.

## 6. What is still needed before implementation can be completed

- Confirm the target platforms (Android, iOS, Web).
- Register the app IDs and generate Firebase client configuration.
- Choose the trusted backend/runtime for token verification and security enforcement.
- Add the provider SDK, platform setup, real auth adapter, auth-state routing, and integration tests.
- Verify the complete flow in Firebase emulators and then in a controlled test project.

Until those steps are complete and tested, the default auth service deliberately fails closed and no real account can be created.


## Email verification gate

For email/password accounts, enable the provider's email verification flow. The Flutter auth contract exposes `sendEmailVerification()`; the registration/login screen requests verification for an unverified account and signs out the pending session. The app router also rejects provider snapshots and auth-state events where `emailVerified` is false. A real Firebase adapter must map Firebase's verified-email state from the provider user object and must never accept a client-supplied verification flag.
