# Learning progress backend contract

## Purpose

The learning UI now depends on the `LearningProgressRepository` interface rather than directly depending on a storage implementation. The current `LearningProgressStore` remains a device-local SharedPreferences adapter. This seam allows a trusted cloud adapter to be added without rewriting lesson and dashboard screens.

## Identity and ownership

- The repository must be created from the authenticated provider UID, never from a user-editable email or display name.
- Every read and write must be scoped to that UID on the trusted backend.
- The server must derive the caller identity from a verified authentication token. A client-supplied UID is not authorization.
- Users may read and change only their own private learning records. Owner/Admin access must be separately authorized and audited.

## Suggested record structure

Store a versioned per-user progress document or normalized records containing:

- schema version and provider UID;
- daily activity completion by day (1–28);
- daily test score, pass status, and server timestamp;
- mistake counters by skill;
- final level exam score, pass status, and server timestamp;
- revision/version metadata for conflict handling.

Do not store authentication tokens, passwords, or secrets in progress records.

## Server-enforced learning rules

The backend must validate all submitted state rather than trusting client UI:

- only days 1–28 are valid;
- a day can be opened only after the previous day passed;
- all six daily activities are required before the daily test;
- daily score must be 0–100 and pass threshold is 70;
- final exam requires all 28 daily tests passed and score is 0–100;
- final exam pass threshold is 60;
- score calculation and pass state must be recomputed or verified server-side from trusted assessment results.

Use atomic transactions to prevent concurrent requests from bypassing day gates or overwriting newer progress. A client must not be able to mark a test passed by directly submitting `passed: true`.

## Offline and synchronization behavior

Before cloud sync is enabled, define:

- whether local progress is a cache or an authoritative source;
- how offline lesson completions are queued;
- how conflicting edits are resolved using server revisions/timestamps;
- how logout and account switching clear in-memory user data;
- how account export and deletion are handled.

Do not silently merge conflicting test scores or promote a user based only on local cached data.

## Security and reliability

- Require HTTPS and provider-token verification.
- Apply per-user authorization rules, request validation, rate limits, and abuse monitoring.
- Keep audit records for score changes, resets, and administrative corrections.
- Back up data and test restore procedures.
- Add integration tests for cross-user access denial, forged scores, concurrent day completion, stale offline updates, and account deletion.

## Current status

Implemented: a Dart `LearningProgressRepository` contract, the existing local SharedPreferences adapter implementing it, and an injectable repository factory on the dashboard.

A Firebase callable-functions backend exists under `functions/src/index.ts`: `getMyProgress` derives the UID from the verified callable auth context; `markMyActivityComplete` validates day/activity identifiers and checks previous-day progression in a transaction; `getDailyAssessment` returns public question data only after all six activities are complete; and `submitDailyTest` validates the complete answer set and computes score/pass status from server-held answer keys before saving them in a transaction. The final level exam now has `getFinalExam` and `submitFinalExam` callables: the server requires all 28 daily tests to be passed, returns five objective questions without answer keys, grades the five skill checks and the seven-non-empty-line writing threshold, and stores the score/pass result under the authenticated user's assessment record in a transaction. The trusted bank now contains six scored multiple-choice checks for every day 1–28. Days 6–28 are generated from the existing lesson definitions, preserving the current grammar, vocabulary, listening, reading, speaking and writing check structure. Public question responses omit answer keys. Unit tests cover question-key secrecy, scoring, malformed submissions and unsupported days. Firebase Functions is configured in `firebase.json`; CI is configured to build and run backend tests, but the latest run has not yet been verified.

A Flutter `FirebaseCallableProgressRepository` adapter has now been added. It calls the authenticated `getMyProgress` and `markMyActivityComplete` functions, maps cloud activity records and final-exam status into the repository contract, and deliberately rejects the repository's score-saving methods because score calculation is owned by assessment callables. The dashboard passes its selected `LearningProgressRepository` into lesson screens, so activity completion uses the injected repository rather than opening local storage unconditionally. It exposes an explicit `useCloudAssessment` option (which requires an injected repository factory); when enabled, the daily-test and final-exam screens fetch public questions and submit question-ID/option-index answers to their respective callable functions, receiving authoritative score/pass results. Both screens use the shared `parsePublicAssessmentQuestions` validator to reject malformed server payloads, duplicate identifiers/categories, invalid option sets, incorrect point allocations, and incomplete question sets before rendering. The default app remains local mode. Cloud progress can be explicitly enabled at build time with `--dart-define=ENABLE_CLOUD_LEARNING_PROGRESS=true` after the callable Functions have been deployed and verified.

Still not implemented: trusted evidence that an activity was genuinely completed (the activity endpoint records a successful in-app check but does not independently verify learning), AI or rubric-based writing-quality scoring (the final exam awards writing points only for seven non-empty lines), trusted offline queue/conflict resolution and production backup/security controls, lockout/Owner alerts, and production backup/security controls. The local adapter is not a secure cloud store and must not be described as one. The callable functions are a scaffold and have not yet been deployed or emulator-integration-tested. The validation and assessment unit tests are configured in the Firebase workflow; their execution has not yet been confirmed for the latest commit. The cloud assessment path in `DailyTestScreen`, dashboard repository injection, and `LevelFinalExamScreen` are guarded by the `ENABLE_CLOUD_LEARNING_PROGRESS` build flag; default builds still use local progress and scoring. The cloud callable path has not yet been integration-tested against the Firebase Emulator. Cloud mode must not be enabled in a release build until Functions deployment and emulator/integration tests have been completed.


## Conversation history

The callable backend now supports private scripted role-play history under
`users/{uid}/conversations/{scenario}` for the `cafe`, `airport`, and
`hotel` scenarios. `saveMyConversation` derives the owner from callable
authentication, validates exactly three non-empty replies (maximum 300
characters each), and transactionally updates the latest replies, completion
count, and server timestamp. `getMyProgress` returns these per-scenario
records. Direct client Firestore writes remain denied by the existing rules.

The Flutter conversation screen exposes an optional completion callback. The
dashboard wires it to `saveMyConversation` only when cloud assessment mode is
explicitly enabled. The default application remains in local mode; therefore
cross-device conversation sync is not active in the default build until the
cloud assessment/progress mode is configured and the callable functions are
deployed. The saved record currently contains the latest three replies and
completion count, not a full multi-session transcript.


## Explicit cloud rollout flag

The authenticated app router supports cloud progress through the compile-time
flag `ENABLE_CLOUD_LEARNING_PROGRESS`. Default builds keep local storage and do
not call cloud progress functions. To build a cloud-enabled client after the
backend has been deployed and tested:

```sh
flutter build web --release --dart-define=ENABLE_CLOUD_LEARNING_PROGRESS=true
```

This flag switches daily progress, daily assessment, final exam and conversation
history to the callable backend. Gamification wallet/streak values, placement
completion, and story rewards remain device-local; they are not synchronized by
this flag.


## Server-side wallet foundation

A private wallet document is stored at `users/{uid}/wallet/main` and is only
read or changed by authenticated callable functions using the Admin SDK.
`getMyWallet` returns normalized heart and gem balances;
`spendMyHeart` atomically consumes one heart; and `buyMyHeart` atomically
exchanges exactly 20 gems for one heart, rejecting purchases at the five-heart
cap or with insufficient gems. The client cannot submit a replacement balance
or choose a purchase price. Pure validation and purchase-rule tests are in
`functions/test/wallet.test.cjs`.

This is backend groundwork only: the Flutter dashboard still reads and changes
the local SharedPreferences wallet. The callable wallet has not been connected
to the UI, migrated from existing local balances, or deployed/integration-tested.
Do not enable it for users until a migration policy and end-to-end tests are
ready. Firestore's catch-all deny rule keeps direct client wallet access closed.


The Flutter client now has a thin `FirebaseWalletRepository` adapter for
`getMyWallet`, `spendMyHeart`, and `buyMyHeart`. Callable responses are
validated before being exposed as a `CloudWalletBalance`; the adapter does not
write Firestore directly. Unit tests cover valid and malformed wallet response
payloads. This adapter is not yet injected into the dashboard/shop: local gem
earning and story/daily-test rewards must first be migrated to server-validated,
idempotent reward events so the cloud shop cannot mix local and cloud balances.


## Server-authoritative XP and daily quest

`markMyActivityComplete` awards 10 XP only when an activity is newly added to that day's completion set. The completion and XP increment share one Firestore transaction, so retries do not award duplicate XP. The server tracks a UTC daily activity count. `claimMyDailyQuest` requires three server-recorded activities and grants 10 gems once per UTC day, atomically updating gamification and wallet documents. `getMyGamification` returns the authenticated user's XP and daily quest state.

This is backend groundwork only. Flutter still uses local XP and wallet values; no local balances are migrated. Functions have not been deployed or emulator-integration-tested. Daily quest dates currently use UTC rather than the learner's local timezone.


## Flutter dashboard rollout status

The opt-in cloud dashboard now reads `getMyGamification` and `getMyWallet` when `ENABLE_CLOUD_LEARNING_PROGRESS=true`. In that mode, displayed XP/level and daily quest progress come from the callable gamification endpoint; heart and gem balances come from the callable wallet endpoint. The daily quest button calls `claimMyDailyQuest`, then refreshes both server snapshots. Callable response parsing is covered by Flutter unit tests. If cloud reward reads fail, the dashboard shows a warning and falls back to device-local display values; a cloud claim still goes through the server and can fail safely.

The dashboard does not yet migrate legacy local XP, hearts, gems, streaks, story rewards, or placement results. It also does not yet expose cloud heart spending or the 20-gem heart purchase in the shop UI. Cloud mode remains opt-in and requires deployed Functions plus successful emulator/integration tests before production use.


## One-time legacy progress import

The opt-in cloud dashboard now exposes an explicit **Import device progress** action in Settings. It displays a consent dialog before sending the local XP, completed-activity count, hearts, and gems to `importMyLegacyProgress`. The callable requires authentication, validates strict bounds (5,000 XP, 500 completed activities, 5 hearts, and 500 gems), and transactionally creates both the wallet and gamification documents only when both are absent. If either cloud document already exists, the import is rejected without merging or overwriting values. A successful import therefore cannot be repeated.

Legacy SharedPreferences values are not cryptographically verifiable; the import is a user-consented, bounded convenience transfer, not proof of earned rewards. Streaks, story rewards, placement results, mistake history, and daily quest claims are deliberately excluded. No automatic migration occurs. The callable and UI are committed but still require Functions deployment and emulator/integration testing before cloud mode is used in production.


## Server-graded story rewards

The three original stories (`bookshop`, `cafe`, and `airport`) can now submit exactly three answer indexes to `completeMyStory`. The callable grades those indexes against answer keys held in the Functions source; clients cannot submit a score or a gem amount. A story passes with at least two correct answers. On the first passing completion only, a Firestore transaction marks the story reward as claimed and grants exactly five gems to the server wallet. Later passing attempts may improve the recorded best score but do not grant additional gems. Failed attempts do not mark completion or grant gems. The Flutter story screen uses this callable only in opt-in cloud mode; local mode retains its existing device-local reward behavior. Callable deployment and emulator/integration tests are still required before production rollout.


## Server-side study streaks and daily-test rewards

In cloud mode, every newly recorded activity increments XP by 10 and the server's UTC daily activity count. The first new activity on a calendar day updates the server-owned study streak: it continues when the previous study date was yesterday, remains unchanged for additional activities on the same date, and resets to one after a missed day. `getMyGamification` returns `streakDays` and `lastStudyDate`, and the dashboard displays the cloud streak when available.

A passing daily test now grants 50 XP and five gems exactly once per day number, in the same Firestore transaction that stores the server-graded result. Retakes cannot repeatedly claim the reward. The Flutter daily-test screen no longer awards a second device-local bonus in cloud mode and reports whether the first-pass reward was granted. Local/offline mode keeps its existing local behavior.

The streak and daily activity counters use UTC dates on the server; this can differ from the learner's local calendar near midnight. Streaks are computed from cloud-recorded lesson activity, not from app-open events. Deploy and test the Functions before enabling cloud mode for production.


The one-time legacy import also carries the device streak count (bounded to 3,650 days) and its last-study date. The server validates the date shape and calendar validity, requires a date when a nonzero streak is supplied, and stores these fields in the cloud gamification record. Imported streaks remain unverified device claims and are not treated as independently verified activity history.


## Cloud mistake review history

When cloud learning progress is enabled, incorrect lesson answers are sent to the authenticated `recordMyMistake` callable. The server validates the skill/activity pairing, day range, and text lengths, then writes the answer record and increments a per-skill counter in a Firestore transaction. `getMyProgress` returns the per-skill totals and the latest 50 records; the dashboard's existing Mistake review card reads those values through the cloud progress repository. Successful writes also update the in-memory review cache so the current session reflects the new mistake immediately.

The client cannot write these records directly because Firestore client writes remain denied by the rules. Mistake content is user-generated and should be treated as private learning data. This feature still requires Functions deployment and emulator/integration verification before cloud mode is used in production. Existing device-local mistake history is not automatically imported.


## One-time device mistake-history import

Cloud mode now exposes a separate, consent-based **Import mistake history**
action in Settings. It reads up to the latest 100 records from the current
device's local learning store and sends them to the authenticated
`importMyLegacyMistakes` callable. The callable validates the skill, day,
activity identifier, text fields and timestamp, derives the account UID from
the verified callable context, and writes the imported records and per-skill
counter increments in one Firestore transaction.

A per-user `migrations/mistakes-v1` marker makes the operation one-time and
prevents duplicate imports on retries or another device. The local history is
not deleted. This migration is separate from the wallet/gamification import
and does not merge, replace or reset cloud mistake history. It is limited to
100 records per user and requires explicit user confirmation in the app.
