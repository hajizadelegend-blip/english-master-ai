# Firestore Security Rules tests

These tests use the Firebase Emulator Suite and never connect to a production project.

## Prerequisites

- Node.js 20 or newer
- Java supported by the installed Firebase CLI
- Firebase CLI installed locally or globally

## Run

From the repository root:

```sh
cd firebase-tests
npm install
cd ..
firebase emulators:exec --only firestore --project demo-english-master-ai "npm --prefix firebase-tests test"
```

The emulator project ID is intentionally a demo ID. Do not replace it with a production project ID for these tests.

## Covered behavior

- Signed-out clients cannot read user data.
- An authenticated user can read only their own profile and progress.
- Cross-user profile/progress reads are denied.
- Client profile and progress writes are denied.
- Unlisted collections and paths are denied by default.

These tests verify Firestore client rules only. They do not test a trusted backend, Firebase Authentication provider setup, server-side role enforcement, or production deployment. Admin SDK operations bypass Firestore Security Rules and must have their own authorization tests.
