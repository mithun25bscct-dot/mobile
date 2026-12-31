# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [e5b14f4] - 2026-12-31 11:20:05 IST

- **Progression**: `c9b5383` --> `b479cc2` --> `e5b14f4`
- **Old Commit Hash**: `c9b5383`
- **New Commit Hash**: `e5b14f4`
- **Timestamp (IST)**: `2026-12-31 11:20:05 IST`
- **Commit Message**: `feat(schedule): add admin Morning/Evening/Night shift rules, duration, member count, and overlap areas`

### Progression Summary
Added the shift_configs table to the shared SQLite schema in AppDatabase for Morning, Evening, and Night shift policy rules.
Created ShiftSlotConfig (with automatic overnight-safe endTime computation) and ShiftConfigRepository with default seeding, transactional saves, and offline sync_queue logging.
Built ShiftConfigScreen allowing Admins to configure start time, duration (1–12h), required member count (1–20), and allowed overlap areas (zone chips), wired into ScheduleScreen and New Balanced Shift auto-fill.
Added real SQLite tests in shift_config_test.dart verifying defaults, overnight end-time wraparound, overlap area persistence, and offline queueing; verified flutter analyze (0 issues) and flutter test (18/18 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were recorded beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The commit directly fulfills the user's request allowing Admins to set Morning, Evening, and Night shift time, duration, member count, and overlap areas.
All analyzer checks and SQLite/widget tests passed cleanly before pushing to origin/main.

---

## [c9b5383] - 2026-12-31 11:18:00 IST

- **Progression**: `0b8c245` --> `d551e13` --> `c9b5383`
- **Old Commit Hash**: `0b8c245`
- **New Commit Hash**: `c9b5383`
- **Timestamp (IST)**: `2026-12-31 11:18:00 IST`
- **Commit Message**: `feat(schedule): add fair duty balancing using per-member assigned, night, weekend, and completed SQLite totals`

### Progression Summary
Added PatrolShift and MemberDutyBalance domain models computing a weighted fairnessScore across total assigned (1.0), night shifts (1.5), weekend shifts (1.5), and completed shifts (0.5).
Implemented ScheduleRepository querying per-member totals directly from SQLite (including strftime('%w', date) for weekends and night-watch hour bounds) with transactional shift creation, status updates, and offline sync_queue logging.
Built ScheduleScreen featuring the Fair Duty Balance Board, Next Up badge, status filters, Night/Weekend chips, and a New Balanced Shift sheet with Auto-Balance candidate recommendation, wired from AdminDashboardScreen.
Added real SQLite duty-balancer tests verifying night/weekend counting, fairest member recommendation, and offline queueing; verified flutter analyze (0 issues) and flutter test (17/17 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were recorded beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The commit directly fulfills the user's request to balance duties using per-member totals for assignment, night, weekend, and completed shifts.
All analyzer checks and SQLite/widget tests passed cleanly before pushing to origin/main.

---

## [0b8c245] - 2026-12-31 11:16:14 IST

- **Progression**: `395a5c7` --> `a23662a` --> `0b8c245`
- **Old Commit Hash**: `395a5c7`
- **New Commit Hash**: `0b8c245`
- **Timestamp (IST)**: `2026-12-31 11:16:14 IST`
- **Commit Message**: `feat(members): add SQLite member management with add/edit/delete, search, and profile view`

### Progression Summary
Added MemberProfile and PatrolZoneOption domain models omitting password hashes from UI state.
Implemented MemberRepository backed by the shared SQLite database with transactional Add (salted SHA-256 hashing), Edit, Delete, sync_queue offline logging, and parameterized search across name, ID, username, and zone/area.
Built MembersScreen, reusable MemberFormSheet, and MemberProfileScreen (duty/attendance stats, role/sync badges, Edit & Delete with confirmation dialog) wired from AdminDashboardScreen.
Added real SQLite CRUD/search tests and widget confirmation tests; verified flutter analyze (0 issues) and flutter test (16/16 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were recorded beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The commit directly implements the user's request for member management (add, edit, delete with confirmation, search by name/ID/area, and view member profile).
All analyzer checks and SQLite/widget tests passed cleanly before pushing to origin/main.

---

## [395a5c7] - 2026-12-31 11:14:21 IST

- **Progression**: `67d916b` --> `f1d456d` --> `395a5c7`
- **Old Commit Hash**: `67d916b`
- **New Commit Hash**: `395a5c7`
- **Timestamp (IST)**: `2026-12-31 11:14:21 IST`
- **Commit Message**: `feat(dashboard): add Admin Dashboard with SQLite member duties, monthly stats, and Bar/Pie charts`

### Progression Summary
Extended the shared SQLite schema in AppDatabase with shifts, shift_members, attendance, and incidents tables plus foreign keys and indexes.
Added DashboardRepository executing real SQLite COUNT, SUM(CASE WHEN ...), LEFT JOIN, GROUP BY, and strftime aggregations for monthly stats, member duty rosters, and online/offline totals.
Built pure-Flutter CustomPainter OfflineOnlineBarChart and OfflineOnlinePieChart widgets matching the Dark Navy / Black / Electric Blue / Cyan tactical theme.
Built AdminDashboardScreen with KPIs, sync queue replay, monthly stats list, and member duty roster, wired from AuthScreen and SplashScreen; verified flutter analyze (0 issues) and flutter test (14/14 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were recorded beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The commit directly fulfills the user's request for an Admin Dashboard with member duty and monthly stats read from SQLite plus offline and online Bar and Pie charts.
All real SQLite aggregation tests and widget tests passed cleanly before pushing to origin/main.

---

## [67d916b] - 2026-12-31 11:08:08 IST

- **Progression**: `859c730` --> `6252d99` --> `67d916b`
- **Old Commit Hash**: `859c730`
- **New Commit Hash**: `67d916b`
- **Timestamp (IST)**: `2026-12-31 11:08:08 IST`
- **Commit Message**: `feat(auth): add offline/online SQLite auth, salted hashing, validation, and role home`

### Progression Summary
Expanded the shared SQLite schema in AppDatabase with zones, users (unique email/username, salted password_hash, FK to zones), sync_queue, and indexes using PRAGMA foreign_keys = ON.
Added AuthValidators enforcing email/username format, password strength (8+ chars with letter and digit), confirm password, name, and optional phone validation.
Implemented AuthRepository with real SQLite transactions for seeding default Admin/Leader/Member accounts, online and offline registration, login by email or username, logout, session restoration, password changes with fresh random salts, and sync_queue replay.
Built AuthScreen and role-aware AuthHomeScreen wired directly from SplashScreen and OnboardingScreen; verified flutter analyze (0 issues) and flutter test (12/12 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were recorded beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
This commit completes the user's request for offline/online registration, login, logout, password change, salted hashing in SQLite, role-based access (Admin, Community Leader, Patrol Member), and input validation.
All real SQLite unit tests and widget tests passed cleanly before pushing to origin/main.

---

## [859c730] - 2026-12-31 11:03:53 IST

- **Progression**: `d005a69` --> `e3f6561` --> `859c730`
- **Old Commit Hash**: `d005a69`
- **New Commit Hash**: `859c730`
- **Timestamp (IST)**: `2026-12-31 11:03:53 IST`
- **Commit Message**: `feat(onboarding): add animated Nightcore Shield splash, 3-page onboarding, and SQLite persistence`

### Progression Summary
Added NightcoreShieldLogo drawn with Flutter CustomPainter featuring a dark-navy faceted core, electric-blue/cyan gradient rim, radar arcs, glow halo, and guard chevron.
Built SplashScreen with scale/fade/glow animation that checks SQLite onboarding completion before routing to OnboardingScreen or AuthEntryPlaceholder.
Built a 3-page OnboardingScreen covering Community Safety, Fair Scheduling, and Patrol Management with Get Started and Login buttons that persist onboarding_completed='true' in the shared SQLite app_settings table.
Added OnboardingRepository, real SQLite sqflite_common_ffi tests, and Splash/Onboarding widget tests; verified flutter analyze (0 issues) and flutter test (7/7 passed), and updated README.md.

### Keylogger Report
No new keylogger entries were added beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The commit directly implements the user's request for the animated Nightcore Shield splash screen, onboarding flow, Get Started / Login CTAs, and SQLite completion tracking.
All static analysis and unit/widget tests passed cleanly before pushing to origin/main.

---

## [d005a69] - 2026-12-31 10:48:39 IST

- **Progression**: `e33446e` --> `66bc883` --> `d005a69`
- **Old Commit Hash**: `e33446e`
- **New Commit Hash**: `d005a69`
- **Timestamp (IST)**: `2026-12-31 10:48:39 IST`
- **Commit Message**: `feat(theme): apply dark navy, black, electric blue, and cyan Material 3 theme`

### Progression Summary
Updated AppTheme with the requested tactical night-watch Material 3 palette: Dark Navy (#0B1F3A) primary, Black (#05070B) background, Electric Blue (#2979FF) accent, Cyan (#00E5FF) secondary, Dark Blue-Grey (#121C2A) cards with subtle borders, and White / Light Grey text.
Set ThemeMode.dark as the default in CommunityPatrolApp and styled the skeleton screen accents with electric blue and cyan.
Updated README.md Technology Used table to document the exact theme palette.
Verified with flutter analyze (0 issues) and flutter test (4/4 passed).

### Keylogger Report
No new keylogger log entries were created beyond setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
The theme changes directly implement the user's explicit palette instruction in chat.
All automated checks passed before committing and pushing to origin/main.

---

## [e33446e] - 2026-12-31 10:43:02 IST

- **Progression**: `170f484` --> `85fcc73` --> `e33446e`
- **Old Commit Hash**: `170f484`
- **New Commit Hash**: `e33446e`
- **Timestamp (IST)**: `2026-12-31 10:43:02 IST`
- **Commit Message**: `fix(security): use List<int> digest buffer in PasswordHasher._derive`

### Progression Summary
Fixed a Dart type assignment error in PasswordHasher._derive where sha256.convert(...).bytes (List<int>) was assigned to a Uint8List-inferred variable.
Pre-encoded saltBytes outside the stretching loop to avoid redundant UTF-8 encoding across 10,000 iterations.
Verified clean static analysis with flutter analyze (No issues found in 1.6s).
Verified all unit and widget tests pass with flutter test (4/4 passed).

### Keylogger Report
No new keystrokes were recorded after setup/keylogger/Windows/logs/2026-12-31__10-22-00.log.
This commit resolves the analyzer and test compilation error caught during Step 3 verification.
The salted password hashing requirement (no plaintext storage) is now tested and green.

---

## [170f484] - 2026-12-31 10:42:15 IST

- **Progression**: `9a1d0f9` --> `b9440dd` --> `170f484`
- **Old Commit Hash**: `9a1d0f9`
- **New Commit Hash**: `170f484`
- **Timestamp (IST)**: `2026-12-31 10:42:15 IST`
- **Commit Message**: `feat(arch): rename project and add Clean Architecture skeleton with salted hasher`

### Progression Summary
Renamed the Flutter package and Android configuration from rainwater_calculator to community_patrol (com.example.community_patrol) and removed the old starter screens.
Added sqflite, path, crypto, and sqflite_common_ffi dependencies for a single shared SQLite database with zero external cloud services.
Created the Clean Architecture folder skeleton under Source-Code/lib/ (core/, shared/widgets/, and features/ across all 9 modules) with Material 3 light/dark theme and reusable widgets.
Added PasswordHasher using random per-user cryptographic salts, iterative SHA-256 stretching, and constant-time comparison alongside unit tests, and updated README.md.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-31__10-22-00.log remains the newest session log in Visual Studio Code.
It aligns with the user's follow-up directives requesting Clean Architecture (core, features, shared widgets) and salted password hashing with no plaintext storage.
No new log entries contradict the changes committed in 170f484.

---

## [9a1d0f9] - 2026-12-31 10:38:47 IST

- **Progression**: `a95a8d8` --> `9a1d0f9`
- **Old Commit Hash**: `a95a8d8`
- **New Commit Hash**: `9a1d0f9`
- **Timestamp (IST)**: `2026-12-31 10:38:47 IST`
- **Commit Message**: `docs(plan): add implementation plan and README for offline community patrol`

### Progression Summary
Added IMPLEMENTATION_PLAN.md defining the staged build plan (M1–M6) for Offline Community Patrol with zero external services.
Specified one shared SQLite database (community_patrol.db) with 9 normalized tables, foreign keys, indexes, transactions, and a sync_queue outbox.
Defined Admin, Community Leader, and Patrol Member role permissions across auth, dashboard, scheduling, attendance, incidents, notifications, and analytics.
Updated README.md with the project overview, architecture constraints, SQLite schema summary, staged plan status, and setup instructions.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-31__10-22-00.log captures the session inside Visual Studio Code for the greatest workspace.
It records the initial request to build Offline Community Patrol in stages without generating the whole app at once.
It also records the strict follow-up constraints: no Firebase/Supabase/cloud/external APIs, one shared SQLite database with real operations, and pushing with a proper README on every change.
The log matches the planning and documentation scope committed in 9a1d0f9 with no app source code added yet.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
