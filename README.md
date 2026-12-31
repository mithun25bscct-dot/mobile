# Offline Community Patrol

> **Platform:** Android & Desktop/Test (Flutter + SQLite)  
> **Package ID:** `com.example.community_patrol` (`community_patrol`)  
> **Database:** Single shared SQLite database (`community_patrol.db`)  
> **Status:** In Progress — Milestone M3 Completed (Fair Duty Balancing & Patrol Scheduling)

---

## Description

**Offline Community Patrol** is a local-first neighborhood watch patrol duty scheduler built with Flutter and a **single shared SQLite database (`community_patrol.db`)**. It runs completely without **Firebase**, **Supabase**, cloud services, or external APIs — no extra app required.

Community administrators, community leaders, and patrol members can coordinate shifts, record attendance, log and triage safety incidents, send local notifications, and review SQL-powered analytics seamlessly in both **online and offline** modes. When offline, changes are written inside SQLite transactions to the working tables and queued in a real `sync_queue` outbox table; switching back online replays and reconciles those queued operations locally.

---

## Hard Constraints & Architecture

- **Zero External Services:** No Firebase, no Supabase, no cloud backend, no external APIs.
- **One Shared SQLite Database:** All modules share `community_patrol.db` with `PRAGMA foreign_keys = ON`, relational tables, indexes, parameterized CRUD, and `db.transaction(...)` writes.
- **Local Role-Based Auth:** Credentials stored and verified locally in the `users` table using `PasswordHasher` (per-user random cryptographic salt + iterative SHA-256 stretching, constant-time comparison — **plaintext passwords are never stored**).
- **Online / Offline Sync Queue:** Real SQLite `sync_queue` table tracks pending offline mutations and reconciles them when switched online.

---

## Roles

| Role | Access Summary |
| :--- | :--- |
| **Admin** | Full access: manage users & roles, patrol zones, shifts, attendance, incidents, broadcasts, analytics, sync queue, and demo reset |
| **Community Leader** | Assigned zone access: create/assign shifts, check attendance, triage/resolve incidents, send broadcast alerts, view zone analytics |
| **Patrol Member** | Field access: view own shifts, check in/out attendance, report incidents, view notifications, view personal stats |

---

## Shared SQLite Schema (`community_patrol.db`)

- `users` — accounts, role, salted password hash, assigned zone
- `zones` — patrol zones and risk levels
- `shifts` — patrol shift schedules, status, and sync state
- `shift_members` — many-to-many assignment join table
- `attendance` — check-in/check-out records and status per shift/member
- `incidents` — reported incidents, severity, category, triage status, resolution note
- `notifications` — local alerts and broadcast inbox
- `sync_queue` — offline-to-online outbox queue with status & timestamps
- `shift_configs` — Admin Morning / Evening / Night start times, durations, required member counts & overlap areas
- `app_settings` — local theme mode, online/offline toggle, and session state

---

## Technology Used

| Category | Technology |
| :--- | :--- |
| **Framework & Language** | Flutter `3.50.4`, Dart `3.14.4` |
| **UI & Design** | Material 3 (`material_ui`) — Dark Navy (`#0B1F3A`) primary, Black (`#05070B`) background, Electric Blue (`#2979FF`) accent, Cyan (`#00E5FF`) secondary, Dark Blue-Grey (`#121C2A`) cards, White & Light Grey text |
| **State Management** | `ChangeNotifier` (`PatrolStore`) |
| **Local Database** | SQLite via `sqflite` + `path` (`sqflite_common_ffi` for tests/desktop) |
| **Testing & Quality** | `flutter analyze`, `flutter test` |
| **Version Control** | Git & GitHub (two-commit progression workflow) |

---

## Staged Build Plan

See [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) for the full design and schema.

| Milestone | Scope | Status |
| :--- | :--- | :---: |
| **Step 1** | Template audit & environment check | Done |
| **Step 2** | Implementation plan & shared SQLite schema | Done |
| **Step 3** | Clean Architecture skeleton (`core/`, `shared/widgets/`, `features/`), SQLite & crypto deps, salted `PasswordHasher` | Done |
| **M0** | Animated Nightcore Shield splash screen (`CustomPainter`), 3-page onboarding (Community Safety, Fair Scheduling, Patrol Management), Get Started / Login CTAs saved in SQLite `app_settings` | Done |
| **M1** | Shared SQLite DB (`app_settings`, `zones`, `users`, `sync_queue`), salted registration/login (email or username), logout, password change, role-based access (Admin / Leader / Member), input validation, offline queue & sync | Done |
| **M2** | Admin Dashboard with member duty roster, monthly SQL stats (`strftime`/`GROUP BY`), pure-Flutter Offline vs Online Bar & Pie charts, sync queue replay | Done |
| **M2.5** | Member Management: Add (salted hash), Edit, Delete (with confirmation), Search by name / ID / username / area, View Member Profile | Done |
| **M3** | Patrol scheduling & fair duty balancer using per-member SQLite totals for assigned, night, weekend, and completed shifts | Done |
| **M3.5** | Admin Shift Rules (`shift_configs`): configure Morning, Evening & Night start time, duration (auto end time), member count & overlap areas | Done |
| **M4** | Attendance check-in / check-out & logs | Next |
| **M5** | Incident reporting, triage & local notifications | Pending |
| **M6** | SQL-powered analytics, admin tools & polish | Pending |

---

## Project Structure

```text
.
├── Source-Code/          # Flutter app (lib/, android/, web/, test/, pubspec.yaml)
│   └── lib/
│       ├── core/         # Constants, AppDatabase (SQLite), PasswordHasher, theme, utils
│       ├── shared/widgets/ # Reusable StatCard, StatusChip, EmptyState widgets
│       └── features/     # auth, dashboard, schedule, attendance, incidents,
│                         # notifications, analytics, sync, profile (domain/data/presentation)
├── apk/                  # Release APK/AAB output location
├── assets/screenshots/   # Milestone development screenshots
├── setup/                # Agent workflow docs & keylogger tooling
├── IMPLEMENTATION_PLAN.md# Full architecture, SQLite schema & milestones
├── CHANGELOG.md          # Commit-by-commit progression log
└── README.md             # Project overview & setup guide
```

---

## Getting Started

```bash
git clone https://github.com/mithun25bscct-dot/mobile.git
cd mobile/Source-Code
flutter pub get
flutter analyze
flutter test
flutter run
```

---

## Changelog

Every milestone and code change is tracked with a two-commit progression workflow in [CHANGELOG.md](CHANGELOG.md).
