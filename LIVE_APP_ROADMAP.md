# Fearless Falcons — Live App Roadmap

This checklist tracks the work required to move the current Flutter prototype toward a production live app. Work proceeds in order where dependencies require it. Do not put credentials or other secrets in this file or commit them to source control.

## Progress

- [x] **0. Repository audit:** Confirmed the app has five primary surfaces, sample club data, a SharedPreferences live-match summary, Supabase configuration/repository scaffolding, and a separate scoring domain engine.
- [x] **0.1 Worktree safety:** Existing user changes are present in `lib/main.dart`, `lib/screens/scoring_screen.dart`, `test/app_test.dart`, `lib/domain/`, `docs/`, and other files. Preserve them; do not reset or replace unrelated work.
- [x] **0.2 Baseline verification:** Flutter 3.47.4/Dart 3.13.3 are installed. Initial `flutter test` had 11 failures; resetting SharedPreferences before each test removed 8 state-leak failures. The current suite has 3 failures (one ambiguous `Matches` finder and two live-score resume/label assertions). `flutter analyze` reports 7 issues in `lib/screens/scoring_screen.dart`.
- [x] **1. Backend contract and database (local draft):** Added normalized club/team/player/series/fixture/match/innings/event tables, constraints, indexes, and JSONB scoring-state/event boundaries in a Supabase migration. A revision-checked RPC serializes event appends and snapshot updates. Hosted application and database validation remain pending.
- [x] **2. Authentication and access control (local draft):** Added profile bootstrap, membership roles, helper functions, and RLS policies for owner/admin/scorer/member access. Hosted Auth invite settings and project-side policy validation remain pending.
- [x] **2.1 Offline persistence foundation:** Added a versioned JSON file database, per-record metadata, coalescing sync outbox, retryable transport interface, active-match/result persistence, and PDF result export. Club/team/player/fixture CRUD is not yet migrated to this store; the outbox has no production Supabase transport yet.
- [ ] **3. Repository integration:** Wire app screens to repository-backed data; handle loading, empty, offline, and error states without masking backend failures.
- [ ] **4. Live scoring persistence:** Integrate the scoring UI with the domain engine; persist deliveries and match state; support safe undo/edit and concurrent updates.
- [ ] **5. Realtime updates:** Deliver persisted match updates to multiple authorized devices and handle reconnects.
- [ ] **6. Stats and results:** Derive match results, season totals, and leaderboards from persisted scorecards, including competition-specific target adjustments.
- [ ] **7. Quality and operations:** Add focused tests, device/integration checks, monitoring, backups, privacy/recovery guidance, and release signing/store setup.

## Permission and access gates

- Local code, tests, and migration files can be prepared without access to a hosted Supabase project.
- Before connecting or deploying to a real Supabase project, provide the project URL and publishable/anon key through a local, uncommitted environment configuration. Never provide or embed a service-role key in the app.
- Authentication and RLS require a decision on who can create accounts and which roles can manage teams, fixtures, and scoring. Confirm those rules before production access policies are finalized.
- Store release requires the owner's developer account, signing credentials, app identity, and privacy/support details; those are not needed for the local implementation phases.

## Update log

- **2026-10-26:** Roadmap created. Initial audit complete. No hosted backend credentials were accessed; no existing changes were reverted.
- **2026-10-26:** User selected invite-only onboarding with Admin, Scorer, and read-only Member roles. Use this as the initial access-policy requirement; confirm any finer-grained permissions before finalizing production RLS.
- **2026-10-26:** Baseline checks run before implementation: analyzer reports 7 issues and widget suite has 11 failing tests. Failures are present in the current worktree and are not yet attributed to this roadmap work.
- **2026-10-26:** Drafted `supabase/migrations/20261026230000_initial_live_app_schema.sql` and `supabase/README.md`. Added an optimistic-revision RPC so scoring events cannot silently overwrite another scorer's newer revision. Supabase CLI, Docker, and a hosted project are not available, so the migration has not been executed.
- **2026-10-26:** Added per-test SharedPreferences isolation in `test/app_test.dart`; tests improved from 11 failures to 3. `flutter analyze` still reports 7 existing warnings/info items. DTD hot restart/reload could not attach to a usable Flutter app; a fresh Chrome run did not connect and was stopped.
- **2026-10-26:** User confirmed a Supabase project exists. Hosted migration/auth validation is still pending until the project is configured locally and migration tooling is available.
- **2026-10-26:** Investigated Android startup/build failure. Kotlin incremental compilation failed because the repository is on `D:` while Pub's package cache is on `C:`. Set `kotlin.incremental=false` in `android/gradle.properties`; standard `flutter build apk --debug` now succeeds. No Android emulator/device is connected, so installation and on-device launch remain unverified.
- **2026-10-27:** Added a Home settings entry point and persistent appearance preferences: accent palette, System/Light/Dark mode, built-in font families, and text scaling. Added an app-icon/splash branding preview with build-time asset guidance. Focused settings test passes; full suite remains at 3 pre-existing scoring/navigation failures. Analyzer has 7 existing scoring-screen warnings/info. Hot restart succeeded on the web app.
- **2026-10-28:** Added the first local JSON persistence layer for live match snapshots and completed results, including record versions, a coalescing outbox, and an injectable sync transport boundary. Added match-result PDF export and focused tests. Cloud transport, guest upload security, and migration of all club entities remain future work. Hot restart succeeded on the web app.
