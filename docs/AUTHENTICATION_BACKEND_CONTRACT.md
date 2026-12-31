# Authentication and account-security integration contract

This document defines the production boundary for authentication. The current Flutter screens and domain models are not a production identity system.

## Identity provider

Use Firebase Authentication (or an equivalent managed OIDC provider) for email/password and Google sign-in. The repository's `FirebaseAuthService` adapter uses Firebase Auth, `google_sign_in` on Android/iOS, and Firebase popup sign-in on Web; it is not active in the default app until real Firebase project configuration is generated and initialized.

- Email/password registration must send a provider-managed verification email. The client must not enter the learning app until the provider reports `emailVerified == true`.
- Email/password sign-in must re-check the provider's current verification claim. If unverified, send a verification email and end the pending client session.
- Implement `sendEmailVerification` using the currently authenticated provider user; never mark an address verified based on a client-side flag.
- Google sign-in must validate the provider-issued ID token. Never grant a role from an email string submitted by the client.
- The backend must verify token signature, issuer, audience, expiry, and verified-email claim.
- The configured Owner identity is `hajizadelegend@gmail.com`. Resolve Owner status only on the trusted backend after successful token verification.
- Do not store raw passwords, Google tokens, or long-lived credentials in application preferences or logs.

## Required backend records

Store user profiles separately from provider credentials. At minimum:

- user ID (provider subject), display name, verified email, role, account status, created/updated timestamps;
- failed password-attempt count, lock expiry, last failure timestamp;
- security-event audit records with actor, target, action, timestamp, and outcome;
- subscription entitlement state sourced from a verified payment provider, never from a client flag.

All writes to attempt counters and lock state must be atomic and rate-limited. Apply additional IP/device throttling and provider protections. Do not expose account-existence details in login errors.

## Fifteen-attempt lock rule

- Count consecutive failed password-authentication attempts per account.
- On attempt 15, set a temporary lock and emit an Owner security alert.
- Lock duration is a server configuration. The Flutter domain policy currently uses a duration supplied by its caller and does not decide production policy.
- Attempts during an active lock must not extend the lock window.
- Reset the counter only after successful provider authentication.
- Owner-assisted unlock requires an independent identity-verification workflow and a recorded audit event.
- The Owner alert must not contain passwords, tokens, or other secrets.

## Login throttling endpoint contract

The client-side `PasswordAttemptState` is a display/domain helper only. Production enforcement must run on a trusted server and use an atomic transaction keyed by the provider UID (never by a client-selected email or local device state).

A backend authentication gateway should:

1. Check the active lock before attempting password authentication and return a generic temporary-unavailable response without extending the existing lock.
2. Increment the consecutive-failure counter atomically only after a confirmed credential failure. Do not count network errors, provider outages, cancellation, or rate-limit responses as wrong passwords.
3. On the 15th consecutive failure, set `lockedUntil` using a server-controlled duration and create one idempotent Owner security-alert event for that lock episode.
4. Return only safe presentation data (for example, `locked`, `remainingAttempts`, and `retryAfterSeconds`). Never return the counter's internal audit history or reveal whether a supplied email belongs to an account.
5. Reset the counter only after successful provider authentication and verified identity. Enforce IP/device throttling in addition to per-account limits.
6. Record alert delivery attempts separately and retry delivery without creating duplicate security events.

Suggested response semantics:
- `allowed`: authentication may proceed.
- `locked`: deny authentication until the server-side lock expires.
- `remainingAttempts`: number of failed attempts before the next lock, clamped to 0–15.
- `retryAfterSeconds`: non-negative server-computed duration; omit or set to 0 when not locked.

Do not implement this as a client-only counter, because reinstalling or modifying the app would bypass it.

## Authorization

Every privileged API must enforce authorization server-side:

- Owner: full account administration, including Admin appointments, user Premium entitlement, bans, and security logs.
- Admin: explicitly scoped moderation and read-only statistics only; no Owner or Admin role escalation.
- User: own profile and learning records only.
- Never trust role, email, subscription, user ID ownership, or score values supplied only by the client.
- Protect the Owner account from deletion or suspension by all non-Owner actors.
- Require recent re-authentication and preferably MFA for destructive Owner actions.

## Data access and recovery

- Enforce per-user database rules for learning progress, scores, notes, and private community content.
- Use HTTPS, provider-managed encryption at rest, least-privilege service identities, backups, and tested restore procedures.
- Keep audit logs append-only for sensitive role, lock, ban, subscription, and account changes.
- Add abuse monitoring, request limits, and security alert delivery with retry handling.

## Client integration checklist

1. Add provider SDK configuration and platform-specific credentials through secure environment/project configuration.
2. Implement email/password and Google sign-in against the provider, expose the provider's current user snapshot, map its auth-state stream to `AuthService.authStateChanges`, implement `sendPasswordResetEmail` using the provider's reset flow, and implement `sendEmailVerification` for the current provider user.
3. Obtain a provider ID token and send it to a trusted backend for verification.
4. Load profile and role from the backend, not local preferences.
5. Restore the provider's current session at startup and listen to `authStateChanges` so sign-in/sign-out events update routing; route authenticated users to the learning-start screen and signed-out users to the auth screen.
6. Add backend functions for lockout, Owner alerts, role changes, subscriptions, and audit logs.
7. Add emulator/integration tests for invalid tokens, role spoofing, cross-user reads, concurrent failed attempts, lock expiry, and verified recovery.

## Current implementation status

Implemented in this repository: the Persian auth UI shell, injectable auth-provider contract with current-session snapshot and auth-state stream, session-aware app router, Firebase Auth SDK dependencies, and a `FirebaseAuthService` adapter for email/password registration and sign-in, native Google sign-in on Android/iOS, Firebase popup sign-in on Web, verification email, password-reset email, and sign-out. Firestore rules restrict client reads to the signed-in user's own profile/progress and deny client writes; emulator rule tests and GitHub Actions workflows have been added. The adapter maps Firebase provider users into the app's immutable-UID identity model and refreshes user state after authentication.

The app still defaults to `UnconfiguredAuthService`. The adapter is not activated until Firebase is initialized with the real project configuration. No Firebase project identifiers, generated `firebase_options.dart`, Android/iOS native configuration, or web configuration have been committed. These must come from the actual Firebase project; do not invent them or commit private service-account credentials. Google provider sign-in also requires enabling Google as a Firebase Authentication provider and configuring the supported platform(s).

Not implemented yet: project-specific Firebase initialization and platform configuration, trusted backend token verification, server-side lockout/alerts, MFA, trusted backend functions for profile/progress writes, subscription verification, and production security monitoring. Firestore client rules are present, but they are not a substitute for backend authorization. Email/password and Google flows are implemented in the adapter but are not active in the default app until configuration is supplied. Do not describe the app as securely authenticated until the provider integration and backend controls are configured and tested.
