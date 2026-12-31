# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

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
