# English Master AI — Product Requirements

Status: implementation specification. Items marked "requires backend/service" are not production-ready until the corresponding infrastructure is configured and tested.

## Product experience
- Product name: English Master AI.
- Platforms: Flutter mobile and web.
- Visual direction: modern blue, white and navy; rounded cards; accessible contrast; light/dark themes; responsive layouts and smooth transitions.
- Main navigation: Home, Learning, Settings and Community, with a prominent central Master AI action. Home is at the bottom-right.
- Home dashboard: daily completion card and progress bar; separate Speaking, Listening, Writing and Reading entry points; central voice-assistant action.

## Account and identity
- First-run registration/login collects first name and last name and supports Google sign-in and password-based account access.
- Google identity must be verified by a trusted authentication provider on the server. Never grant privileges based only on a typed email address.
- Owner identity: hajizadelegend@gmail.com, verified server-side. Exactly one primary Owner.
- Owner can manage Premium status, user bans, admins, user activity/statistics, revenue where available, and security logs.
- Admins have limited permissions. Only Owner can appoint/manage admins. Admins cannot promote themselves, change ownership, or ban/remove the Owner.
- Production authentication, recovery, session handling and role enforcement require Firebase/Supabase or an equivalent trusted backend; UI-only checks are not security.

## Learning path
- First login offers (1) start from zero or (2) take a placement test.
- Levels: A1, A2, B1, B2, C1 and C2.
- Each level is a 4-week / 28-day learning cycle, adapted to the learner's level.
- Daily curriculum: Vocabulary, Grammar, Listening, Writing, Reading and Speaking, followed by a daily test.
- Daily test pass mark: 70/100. Below 70, the learner repeats the relevant material and receives targeted teaching and similar practice until mastery; do not advance to the next day until passing.
- Save progress automatically and resume at the exact unfinished point. Preserve completed lessons and scores; allow catch-up for missed days.
- Four skills can also be opened and studied independently.
- Learning dashboard shows daily completion percentage, completed-day count and separate mistake counts for Grammar, Vocabulary, Listening, Writing, Reading and Speaking.
- After 28 days, run a comprehensive level test. It must be generated only from content actually taught/studied by that learner in the completed level. Questions may be novel but must assess taught material; include practical application, not only memorization.
- Final test categories and weights: Grammar 15, Vocabulary 15, Listening 15, Reading 15, Speaking 20, Writing 20 (total 100). The required seven-line paragraph is part of Writing, not a separate category.
- Final score below 60 repeats the same level; 60 or above advances. Suggested display bands: 60–79 pass, 80–89 good, 90–100 excellent. No per-skill minimum is currently mandated.

## Master AI and learning tools
- Master AI companion supports voice conversation, listens and responds, and corrects grammar and pronunciation.
- Free tier: general questions, conversation practice, grammar and pronunciation feedback with clearly defined usage limits.
- Premium: expanded access and advanced teaching/conversation features. Do not promise literally unlimited answers; apply provider safety and technical limits transparently.
- Real pronunciation assessment needs audio processing / speech recognition and pronunciation scoring; transcript-only checking is insufficient.
- Accepted learning features: Smart Daily Plan, Pronunciation Lab, vocabulary notebook, Grammar Lab, Interactive Stories, weekly intelligent report, Friendly Teacher / Strict Teacher / Conversation Partner personas, AI Interviewer, Accent Training, Listening Center, AI Writing Checker, Daily Challenge, IELTS/TOEFL practice, Idioms & Phrases, Real-Life Simulator, Learning Roadmap, Smart Vocabulary Review, Learning Style Analysis, level certificates, AI Personal Coach, English Thinking Mode, real-time conversation correction, AI Teacher Avatar, Weakness Detector, Adaptive Learning, Emotional Speaking Coach, Mouth Pronunciation Guide, Word Builder, Dictation Master, Reading Comprehension, Sentence Builder, Synonyms & Antonyms, English Learning World, Trophy Room, Word of the Day, Multiplayer Challenge, Streak Protection, Skill Radar, Learning Journal, Grammar Mastery Map, Offline Learning, Monthly Progress Report, AI Never Forget System, English Life Simulation and Personal AI Evolution.
- Community/social additions: friends, peer speaking, groups and group learning.

## Community and rewards
- Sharing modes: private (content visible only to the learner and Master AI) and public (visible to community members).
- Public posts support comments, Like and Dislike.
- Insults/profanity trigger a 24-hour Community restriction, with moderation safeguards and an appeal path. Automated moderation is fallible and must not be the only enforcement mechanism for severe cases.
- Weekly overall leaderboard considers activity, accuracy/fewest mistakes and scores; winner receives one Premium subscription.
- Separate weekly Speaking leaderboard; winner based on speaking activity and fewest speaking errors receives Premium.
- Monthly overall top learner receives two months of Premium.
- Leaderboard scoring must be transparent, level-aware and protected against cheating / repeated low-quality activity.

## Settings
- Sign out.
- Light/dark theme.
- Master AI voice speed: Slow, Normal, Fast.
- App language: Persian or English.

### Password-attempt lockout implementation rule
- The 15th consecutive failed password attempt triggers a temporary lock and an Owner security alert.
- Lock duration is a backend configuration, not a client-side constant.
- Further password attempts during an active lock must not extend the lock window.
- Successful login resets the failure counter only after the identity provider verifies the user.
- Owner-assisted unlock requires a separate identity-verification workflow and must be audit-logged.
- Attempt counters and lock state must be stored and updated atomically on the backend to prevent bypass across devices and concurrent requests.
- The app-side `PasswordAttemptState` class is a tested domain policy only; it does not enforce security until connected to server-side authentication.

## Security and privacy
- Enforce authorization and per-user data isolation on the server; use HTTPS and encrypt sensitive data at rest where supported.
- Rate-limit authentication and sensitive endpoints; detect suspicious behavior; protect Premium, scores and leaderboard calculations from client-side tampering.
- After 15 incorrect password attempts, temporarily lock password login for the account and alert the Owner. Record failed attempts and allow recovery/unlock only after identity verification. Lock duration and escalation policy must be configured securely on the backend. Apply provider-specific protections to Google sign-in as well.
- Owner account protections: two-factor authentication, re-authentication for destructive actions, suspicious-login alerts, session revocation, and protection against deletion or banning by other roles.
- Audit login events, failed attempts, admin/owner actions and other sensitive operations.
- Backups and tested recovery procedures.
- Privacy mode must prevent public exposure of private learning content and voice/conversation records.

## Delivery and implementation notes
- This document records the agreed product scope; it is not evidence that the listed services are already implemented.
- Implement in safe, reviewable increments on a feature branch. Do not overwrite unrelated existing files or merge to the default branch without review.
- Backend-dependent features need a selected backend, credentials/secrets stored outside source control, database schema, security rules, tests and deployment configuration.
- AI, voice, payments/subscriptions, push notifications, moderation and leaderboard rewards need service integration and operational policies before launch.
