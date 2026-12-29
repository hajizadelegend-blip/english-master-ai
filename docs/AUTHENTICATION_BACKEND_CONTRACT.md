# Authentication and account-security integration contract

This document defines the production boundary for authentication. The current Flutter screens and domain models are not a production identity system.

## Identity provider

Use Firebase Authentication (or an equivalent managed OIDC provider) for email/password and Google sign-in.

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

Implemented in this repository: the Persian auth UI shell, injectable auth-provider contract with current-session snapshot and auth-state stream, session-aware app router, Owner-role policy model, password-attempt domain model, and unit tests.

Not implemented yet: provider SDK setup, real Google/email authentication, production verification-email delivery, trusted backend token verification, server-side lockout/alerts, MFA, database authorization rules, subscription verification, and production security monitoring. Do not describe the app as securely authenticated until these are implemented and tested.
