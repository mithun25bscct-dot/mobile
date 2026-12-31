# Implementation Plan — Offline Community Patrol

## 1. Goal

**App Name:** Offline Community Patrol (`community_patrol`, package `com.example.community_patrol`)

**Statement:** A neighborhood watch patrol duty scheduler that works **100% locally** in both **online and offline modes** — with **no Firebase, no Supabase, no cloud services, and no external APIs**. It supports three role-based accounts (**Admin**, **Community Leader**, and **Patrol Member**) to coordinate patrol shifts, record attendance, log incidents, receive local notifications, and review patrol analytics.

**Outcome:** A complete, Material 3 (light + dark) Flutter application running on Android and Web with local role-based authentication, persistent local storage, an outbox sync queue demonstrating offline-to-online reconciliation against a local simulated server store, unit/widget tests, real screenshots, and release `.apk` / `.aab` artifacts.

---

## 2. Hard Constraint: Zero External Services

- **No Firebase**, **no Supabase**, **no cloud backend**, **no REST/GraphQL external APIs**.
- **No extra app needed:** Everything runs inside this single Flutter app.
- **One Shared SQLite Database (`community_patrol.db`):** Powered by `sqflite` (native SQLite on Android) and `sqflite_common_ffi` (real SQLite for tests/desktop) with `path`.
  - All modules (Auth, Zones, Shifts, Attendance, Incidents, Notifications, Analytics, and Sync Queue) share one normalized relational schema with foreign keys (`PRAGMA foreign_keys = ON`), indexes, transactions, and real SQL queries (including `COUNT`/`GROUP BY` aggregations for Analytics).
- **Local Online/Offline Sync Engine:** A toggleable connectivity mode (`Online` / `Offline`) plus a real SQLite **`sync_queue`** table (outbox).
  - While **Offline**: creates/updates execute inside a SQLite transaction that writes both the module row (`sync_state = 'pending'`) and a `sync_queue` row (`status = 'pending'`).
  - When **Online** (or when the user taps **Sync Now**): a SQLite transaction replays pending `sync_queue` rows, updates each target table row to `sync_state = 'synced'`, and stamps `synced_at` in `sync_queue`.
- **No external auth providers:** Credentials are verified locally against the `users` SQLite table using salted SHA-256 hashes (pure Dart, zero cloud calls).

---

## 3. Roles & Permissions

| Capability | Admin | Community Leader | Patrol Member |
| :--- | :---: | :---: | :---: |
| Sign in / Sign out / Switch demo account | Yes | Yes | Yes |
| View Dashboard & Online/Offline status | Yes | Yes | Yes |
| Manage Users & Roles | Yes | View team only | Own profile |
| Create / Edit / Delete Patrol Zones | Yes | View | View |
| Create / Assign / Edit Patrol Shifts | Yes | Yes (assigned zone) | View own shifts |
| Check In / Check Out Attendance | Yes | Yes | Yes (own shifts) |
| Report Incidents | Yes | Yes | Yes |
| Triage / Resolve Incidents | Yes | Yes | View / add note |
| Receive & Mark Notifications Read | Yes | Yes | Yes |
| Send Broadcast Alerts | Yes | Yes | No |
| View Analytics | Full community | Zone-level | Personal stats |
| Trigger Sync / Clear Demo Data | Yes | Sync only | Sync only |

---

## 4. Screens & Bottom Navigation

### Screens (one line each)
1. **Login / Role Auth Screen (`auth_screen.dart`):** Local sign-in with email/PIN, quick demo role selector (Admin, Community Leader, Patrol Member), and new member registration.
2. **Dashboard Screen (`dashboard_screen.dart`):** Role-aware summary showing active shift, online/offline sync banner, quick actions, pending outbox count, and recent alerts.
3. **Schedule Screen (`schedule_screen.dart`):** Patrol shift calendar/list with zone & status filters, shift creation/assignment sheet (Admin/Leader), and shift detail view.
4. **Attendance Screen (`attendance_screen.dart`):** Check-in / check-out controls with local timestamp, shift verification note, attendance status badges (`Present`, `Late`, `Absent`, `On Duty`), and history log.
5. **Incidents Screen (`incidents_screen.dart`):** Incident report form (category, severity, zone, description), filterable list, triage status updates (`Open`, `Investigating`, `Resolved`), and detail sheet.
6. **Notifications Screen (`notifications_screen.dart`):** Local inbox with unread badge, mark-as-read actions, filter by type, and broadcast composer (Admin/Leader).
7. **Analytics Screen (`analytics_screen.dart`):** Pure-Flutter visual charts (`CustomPaint`/bars) for attendance rate, shifts completed, incident severity breakdown, and zone coverage.
8. **Admin / Profile Sheet (`profile_screen.dart`):** User profile, role badge, light/dark theme toggle, online/offline mode toggle, sync queue inspector, and user/zone management (Admin).

### Bottom Navigation (5 tabs, Material 3 `NavigationBar`)
1. **Home** → `DashboardScreen`
2. **Schedule** → `ScheduleScreen`
3. **Attendance** → `AttendanceScreen`
4. **Incidents** → `IncidentsScreen`
5. **Analytics** → `AnalyticsScreen`

Notifications (with unread count badge) and Profile / Sync / Theme controls live cleanly in the persistent top `AppBar` actions.

---

## 5. Data Model & Shared SQLite Schema (`community_patrol.db`)

All modules share one `DatabaseHelper` singleton managing `community_patrol.db` (schema version `1`, `PRAGMA foreign_keys = ON`).

### Relational Tables
- **`users`** (`id` PK, `name`, `email` UNIQUE, `password_hash`, `role`, `zone_id` FK→`zones.id`, `phone`, `is_active`, `created_at`)
- **`zones`** (`id` PK, `name` UNIQUE, `description`, `risk_level`, `created_at`)
- **`shifts`** (`id` PK, `title`, `zone_id` FK→`zones.id`, `leader_id` FK→`users.id`, `date`, `start_time`, `end_time`, `status`, `notes`, `sync_state`, `created_at`, `updated_at`)
- **`shift_members`** (`shift_id` FK→`shifts.id` ON DELETE CASCADE, `member_id` FK→`users.id` ON DELETE CASCADE, PRIMARY KEY (`shift_id`, `member_id`))
- **`attendance`** (`id` PK, `shift_id` FK→`shifts.id` ON DELETE CASCADE, `member_id` FK→`users.id`, `status`, `check_in_at`, `check_out_at`, `note`, `sync_state`, UNIQUE(`shift_id`, `member_id`))
- **`incidents`** (`id` PK, `title`, `category`, `severity`, `zone_id` FK→`zones.id`, `reported_by_id` FK→`users.id`, `description`, `status`, `resolution_note`, `sync_state`, `created_at`, `updated_at`)
- **`notifications`** (`id` PK, `title`, `message`, `type`, `target_role`, `target_user_id` FK→`users.id`, `is_read`, `created_at`)
- **`sync_queue`** (`id` PK, `entity_type`, `entity_id`, `action`, `payload_json`, `status`, `queued_at`, `synced_at`)
- **`app_settings`** (`key` PK, `value`) — stores `theme_mode`, `is_online`, `session_user_id`, `seeded_v1`

### Indexes
- `idx_shifts_date_status` on `shifts(date, status)`
- `idx_attendance_member` on `attendance(member_id, status)`
- `idx_incidents_status_severity` on `incidents(status, severity)`
- `idx_notifications_read` on `notifications(is_read, created_at)`
- `idx_sync_queue_status` on `sync_queue(status, queued_at)`

### Real Database Operations
- CRUD uses parameterized `db.insert`, `db.query`, `db.update`, `db.delete` — never string interpolation.
- Multi-table writes (e.g., creating a shift + `shift_members` + `sync_queue` + notification) run inside `db.transaction(...)`.
- Analytics queries run real SQL `COUNT(*)`, `SUM(CASE WHEN ...)`, and `GROUP BY` aggregations directly against SQLite.

---

## 6. Theme & `lib/` Folder Structure

### Theme
- Material 3 (`useMaterial3: true`), light + dark + system modes.
- Seed color: Tactical Slate Teal (`#0F5E63`) with semantic status colors for severity (`low` green, `medium` amber, `high` orange, `critical` red) and sync state (`online` emerald, `offline` amber, `pending` slate).
- Accessible contrast, rounded cards (`borderRadius: 16–20`), clear typography hierarchy.

### Folder Structure (`Source-Code/lib/`)
```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants.dart          # App constants, storage keys, role labels
│   ├── crypto_utils.dart       # Pure-Dart local salted SHA-256 helper
│   └── date_utils.dart         # Formatting helpers (no external API)
├── models/
│   ├── app_user.dart
│   ├── patrol_zone.dart
│   ├── patrol_shift.dart
│   ├── attendance_record.dart
│   ├── incident_report.dart
│   ├── app_notification.dart
│   └── sync_queue_item.dart
├── services/
│   ├── database_helper.dart        # Single shared SQLite DB (schema, FK, indexes)
│   ├── patrol_repository.dart      # Real SQLite CRUD, transactions & SQL analytics
│   ├── seed_data_service.dart      # One-time transactional demo seed
│   └── sync_service.dart           # SQLite sync_queue outbox replay engine
├── providers/
│   └── patrol_store.dart           # Central ChangeNotifier state controller
├── theme/
│   └── app_theme.dart              # Material 3 light & dark themes
├── widgets/
│   ├── sync_status_banner.dart     # Online/Offline badge & Sync Now trigger
│   ├── stat_card.dart              # Compact KPI card
│   ├── status_chip.dart            # Severity / role / sync badges
│   ├── bar_chart_card.dart         # Pure-Flutter CustomPaint chart widget
│   └── empty_state.dart            # Friendly empty list state
└── screens/
    ├── auth_screen.dart
    ├── main_shell.dart
    ├── dashboard_screen.dart
    ├── schedule_screen.dart
    ├── attendance_screen.dart
    ├── incidents_screen.dart
    ├── notifications_screen.dart
    ├── analytics_screen.dart
    └── profile_screen.dart
```

---

## 7. Milestones (M1 – M6)

| Milestone | Delivers | Screenshot |
| :--- | :--- | :--- |
| **M1** — Shared SQLite DB, Models & Local Auth | `DatabaseHelper` (`community_patrol.db`), schema/FK/indexes, models, `PatrolRepository`, `SeedDataService`, `SyncService`, pure-Dart auth hashing, `AuthScreen` (Admin / Leader / Member) | `assets/screenshots/01-auth-login.png` |
| **M2** — App Shell, Dashboard & Offline Sync | `MainShell` (5-tab `NavigationBar`, `AppBar` with notification badge & profile), role-aware `DashboardScreen`, live Online/Offline toggle, `SyncStatusBanner`, outbox queue counter & Sync Now | `assets/screenshots/02-dashboard.png` |
| **M3** — Patrol Scheduling | `ScheduleScreen` with zone/status filters, shift cards, shift detail sheet, Admin/Leader shift creation & member assignment, offline queueing | `assets/screenshots/03-schedule.png` |
| **M4** — Attendance Tracking | `AttendanceScreen` with one-tap Check In / Check Out, status calculation (`Present`, `Late`, `On Duty`, `Absent`), notes, history filter | `assets/screenshots/04-attendance.png` |
| **M5** — Incident Reporting & Notifications | `IncidentsScreen` (create report, severity/category chips, Leader/Admin triage & resolve) + `NotificationsScreen` (inbox, mark read, broadcast alert) | `assets/screenshots/05-incidents-notifications.png` |
| **M6** — Analytics, Admin Management & Polish | `AnalyticsScreen` (pure-Flutter charts for attendance, shift completion, incident severity & zones), `ProfileScreen` (user/zone admin tools, theme switch, sync queue inspector, reset demo data) | `assets/screenshots/06-analytics.png` |

---

## 8. Verification Plan (Every Milestone)

1. `flutter analyze` — must report **0 errors** (fix any warnings introduced).
2. `flutter test` — unit tests for models/services/sync queue and widget tests for key screens; all passing.
3. Run app on Chrome (`flutter run -d chrome --web-port=8080`) and capture screenshot to `assets/screenshots/NN-short-name.png`.
4. Commit checkpoint using the `commit-progression-changelog-builder` workflow (change commit + `docs(changelog)` commit, then push to `origin`).

---

## 9. Risks & Open Questions

- **SQLite Platform Support:** `sqflite` runs natively on Android, and `sqflite_common_ffi` enables real SQLite in `flutter test` on Windows/CI. Note that Flutter Web does not support native `sqflite` without `sqflite_common_ffi_web` (WASM/worker files); we will add `sqflite_common_ffi_web` only if needed for Chrome screenshot capture, or run Android emulator/device for native SQLite verification.
- **Template Rename:** `Source-Code/` currently uses `rainwater_calculator` as the package name. Step 3 will rename `pubspec.yaml`, Android `namespace`/`applicationId`, and `MainActivity.kt` path to `community_patrol` / `com.example.community_patrol`.
- **Keylogger / Commit Workflow:** `setup/keylogger/Windows/logs/.gitkeep` is missing (logs directory already exists with active log files). We will preserve existing logs and follow the two-commit progression workflow.
- **Open Question (Optional):** Do you want demo accounts pre-seeded (e.g., `admin@patrol.local`, `leader@patrol.local`, `member@patrol.local` with quick-fill buttons for easy testing)? Defaulting to **yes** in this plan.
