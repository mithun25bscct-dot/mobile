import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/security/password_hasher.dart';
import '../domain/dashboard_stats.dart';

/// Repository powering the Admin Dashboard via **real SQLite queries**
/// (`COUNT`, `SUM(CASE WHEN ...)`, `LEFT JOIN`, `GROUP BY`, `strftime`).
class DashboardRepository {
  DashboardRepository({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  static const String _seededKey = 'dashboard_ops_seeded_v1';
  static const List<String> _monthNames = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Seeds realistic multi-month shifts, attendance, incidents, and extra
  /// patrol members (salted password hashes only!) if not already seeded.
  Future<void> seedOperationalDataIfNeeded({
    int hashIterations = PasswordHasher.defaultIterations,
  }) async {
    final alreadySeeded = await _db.getSetting(_seededKey);
    if (alreadySeeded == 'true') return;

    final db = await _db.database;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();

    await db.transaction((txn) async {
      // Ensure 2 additional patrol members exist so the Member Duty roster is rich.
      final extraMembers = [
        {
          'id': 'user_member_2',
          'name': 'Divya Sharma',
          'username': 'divya_s',
          'email': 'divya@patrol.local',
          'password_hash': PasswordHasher.hashPassword(
            'Patrol#2026',
            iterations: hashIterations,
          ),
          'role': UserRole.member.value,
          'zone_id': 'zone_north',
          'phone': '+91 98765 00004',
          'is_active': 1,
          'sync_state': SyncState.synced.value,
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': 'user_member_3',
          'name': 'Rohan Verma',
          'username': 'rohan_v',
          'email': 'rohan@patrol.local',
          'password_hash': PasswordHasher.hashPassword(
            'Patrol#2026',
            iterations: hashIterations,
          ),
          'role': UserRole.member.value,
          'zone_id': 'zone_central',
          'phone': '+91 98765 00005',
          'is_active': 1,
          'sync_state': SyncState.pending.value,
          'created_at': nowIso,
          'updated_at': nowIso,
        },
      ];
      for (final m in extraMembers) {
        await txn.insert('users', m, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // Generate 4 months of patrol shifts leading up to the current month.
      final monthDefs = [
        (offset: -3, online: 5, offline: 1),
        (offset: -2, online: 6, offline: 2),
        (offset: -1, online: 7, offline: 3),
        (offset: 0, online: 6, offline: 4),
      ];

      final zoneIds = ['zone_north', 'zone_central', 'zone_east'];
      final memberIds = ['user_member', 'user_member_2', 'user_member_3', 'user_leader'];

      int shiftIdx = 1;
      for (final def in monthDefs) {
        final monthDate = DateTime(now.year, now.month + def.offset, 1);
        final totalForMonth = def.online + def.offline;

        for (var i = 0; i < totalForMonth; i++) {
          final day = ((i * 2) + 2).clamp(1, 27);
          final dateStr =
              '${monthDate.year.toString().padLeft(4, '0')}-${monthDate.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
          final isOffline = i >= def.online;
          final syncState = isOffline ? SyncState.pending.value : SyncState.synced.value;
          final status = (def.offset == 0 && i >= totalForMonth - 2)
              ? 'scheduled'
              : 'completed';
          final shiftId = 'shift_seed_$shiftIdx';
          final zoneId = zoneIds[i % zoneIds.length];

          await txn.insert(
            'shifts',
            {
              'id': shiftId,
              'title': 'Watch Round #${shiftIdx.toString().padLeft(2, '0')}',
              'zone_id': zoneId,
              'leader_id': 'user_leader',
              'date': dateStr,
              'start_time': i.isEven ? '18:00' : '22:00',
              'end_time': i.isEven ? '21:00' : '01:00',
              'status': status,
              'notes': isOffline
                  ? 'Logged offline in low-signal area'
                  : 'Verified patrol checkpoint',
              'sync_state': syncState,
              'created_at': '${dateStr}T17:30:00',
              'updated_at': '${dateStr}T21:10:00',
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );

          final assignedA = memberIds[i % memberIds.length];
          final assignedB = memberIds[(i + 1) % memberIds.length];
          for (final mid in {assignedA, assignedB}) {
            await txn.insert(
              'shift_members',
              {'shift_id': shiftId, 'member_id': mid},
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );

            if (status == 'completed') {
              final attStatus = (shiftIdx + mid.hashCode) % 7 == 0
                  ? 'late'
                  : (shiftIdx % 11 == 0 && mid == assignedB ? 'absent' : 'present');
              await txn.insert(
                'attendance',
                {
                  'id': 'att_${shiftId}_$mid',
                  'shift_id': shiftId,
                  'member_id': mid,
                  'status': attStatus,
                  'check_in_at': attStatus == 'absent' ? null : '${dateStr}T18:04:00',
                  'check_out_at': attStatus == 'absent' ? null : '${dateStr}T21:00:00',
                  'note': isOffline ? 'Recorded offline' : null,
                  'sync_state': syncState,
                },
                conflictAlgorithm: ConflictAlgorithm.ignore,
              );
            }
          }

          if (isOffline) {
            await txn.insert(
              'sync_queue',
              {
                'id': 'sync_seed_$shiftId',
                'entity_type': 'shifts',
                'entity_id': shiftId,
                'action': 'create',
                'payload_json': '{"id":"$shiftId","date":"$dateStr"}',
                'status': 'pending',
                'queued_at': '${dateStr}T21:05:00',
                'synced_at': null,
              },
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }

          shiftIdx += 1;
        }
      }

      // Seed 3 sample incidents (1 pending offline).
      final incidents = [
        {
          'id': 'inc_seed_1',
          'title': 'Broken streetlight near bus stop',
          'category': 'lighting',
          'severity': 'medium',
          'zone_id': 'zone_central',
          'reported_by_id': 'user_member',
          'description': 'Pole #14 flickering and dark after 19:30.',
          'status': 'open',
          'resolution_note': null,
          'sync_state': SyncState.synced.value,
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': 'inc_seed_2',
          'title': 'Unattended gate left open',
          'category': 'hazard',
          'severity': 'high',
          'zone_id': 'zone_east',
          'reported_by_id': 'user_member_2',
          'description': 'South park service gate unlatched during night check.',
          'status': 'investigating',
          'resolution_note': 'Leader dispatched for inspection.',
          'sync_state': SyncState.pending.value,
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': 'inc_seed_3',
          'title': 'Loud noise near school lane',
          'category': 'noise',
          'severity': 'low',
          'zone_id': 'zone_north',
          'reported_by_id': 'user_leader',
          'description': 'Resolved after warning to parked vehicle.',
          'status': 'resolved',
          'resolution_note': 'Cleared at 22:40.',
          'sync_state': SyncState.synced.value,
          'created_at': nowIso,
          'updated_at': nowIso,
        },
      ];
      for (final inc in incidents) {
        await txn.insert('incidents', inc, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      await txn.insert(
        'app_settings',
        {'key': _seededKey, 'value': 'true'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Queries all Admin Dashboard KPIs, monthly stats, member duty summaries,
  /// and online/offline chart totals directly from SQLite.
  Future<AdminDashboardStats> loadAdminStats() async {
    final db = await _db.database;
    final onlineRaw = await _db.getSetting(AppConstants.settingIsOnline);
    final isOnline = onlineRaw == null ? true : onlineRaw == 'true';

    // 1. Headline KPIs
    final totalMembers = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM users WHERE is_active = 1'),
        ) ??
        0;
    final totalZones = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM zones'),
        ) ??
        0;
    final shiftTotals = (await db.rawQuery('''
      SELECT
        COUNT(*) AS total,
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed
      FROM shifts
    ''')).first;
    final totalShifts = (shiftTotals['total'] as int?) ?? 0;
    final completedShifts = (shiftTotals['completed'] as int?) ?? 0;

    final openIncidents = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM incidents WHERE status IN ('open', 'investigating')",
          ),
        ) ??
        0;

    final attTotals = (await db.rawQuery('''
      SELECT
        COUNT(*) AS total,
        SUM(CASE WHEN status IN ('present', 'late', 'onDuty') THEN 1 ELSE 0 END) AS attended
      FROM attendance
    ''')).first;
    final attTotal = (attTotals['total'] as int?) ?? 0;
    final attAttended = (attTotals['attended'] as int?) ?? 0;
    final overallAttendanceRate =
        attTotal == 0 ? 0.0 : (attAttended / attTotal) * 100.0;

    // 2. Monthly duty stats (grouped via SQLite strftime)
    final monthlyRows = await db.rawQuery('''
      SELECT
        strftime('%Y-%m', s.date) AS month_key,
        SUM(CASE WHEN s.sync_state = 'synced' THEN 1 ELSE 0 END) AS online_cnt,
        SUM(CASE WHEN s.sync_state != 'synced' THEN 1 ELSE 0 END) AS offline_cnt,
        SUM(CASE WHEN s.status = 'completed' THEN 1 ELSE 0 END) AS completed_cnt,
        SUM(CASE WHEN s.status = 'scheduled' THEN 1 ELSE 0 END) AS scheduled_cnt,
        (
          SELECT CASE
            WHEN COUNT(a.id) = 0 THEN 0.0
            ELSE (SUM(CASE WHEN a.status IN ('present','late','onDuty') THEN 1 ELSE 0 END) * 100.0) / COUNT(a.id)
          END
          FROM attendance a
          INNER JOIN shifts s2 ON s2.id = a.shift_id
          WHERE strftime('%Y-%m', s2.date) = strftime('%Y-%m', s.date)
        ) AS att_rate
      FROM shifts s
      GROUP BY strftime('%Y-%m', s.date)
      ORDER BY month_key ASC
    ''');

    final monthlyStats = monthlyRows.map((row) {
      final key = row['month_key'] as String? ?? '0000-00';
      final parts = key.split('-');
      final mNum = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
      final label = (mNum >= 1 && mNum <= 12) ? _monthNames[mNum] : key;
      return MonthlyDutyStat(
        monthKey: key,
        monthLabel: label,
        onlineCount: (row['online_cnt'] as int?) ?? 0,
        offlineCount: (row['offline_cnt'] as int?) ?? 0,
        completedShifts: (row['completed_cnt'] as int?) ?? 0,
        scheduledShifts: (row['scheduled_cnt'] as int?) ?? 0,
        attendanceRate: ((row['att_rate'] as num?) ?? 0).toDouble(),
      );
    }).toList();

    // 3. Member duty summaries (JOIN users, zones, shift_members, shifts, attendance)
    final memberRows = await db.rawQuery('''
      SELECT
        u.id,
        u.name,
        u.username,
        u.role,
        COALESCE(z.name, 'Unassigned') AS zone_name,
        COUNT(DISTINCT sm.shift_id) AS assigned_shifts,
        COUNT(DISTINCT CASE WHEN s.status = 'completed' THEN s.id END) AS completed_shifts,
        COUNT(DISTINCT CASE WHEN a.status IN ('present','late','onDuty') THEN a.id END) AS present_cnt,
        COUNT(DISTINCT a.id) AS att_records
      FROM users u
      LEFT JOIN zones z ON z.id = u.zone_id
      LEFT JOIN shift_members sm ON sm.member_id = u.id
      LEFT JOIN shifts s ON s.id = sm.shift_id
      LEFT JOIN attendance a ON a.member_id = u.id AND a.shift_id = sm.shift_id
      WHERE u.is_active = 1
      GROUP BY u.id
      ORDER BY assigned_shifts DESC, u.name ASC
    ''');

    final memberDuties = memberRows.map((row) {
      final attRecords = (row['att_records'] as int?) ?? 0;
      final presentCnt = (row['present_cnt'] as int?) ?? 0;
      return MemberDutySummary(
        memberId: row['id'] as String,
        name: row['name'] as String,
        username: row['username'] as String,
        role: UserRole.fromValue(row['role'] as String),
        zoneName: row['zone_name'] as String,
        assignedShifts: (row['assigned_shifts'] as int?) ?? 0,
        completedShifts: (row['completed_shifts'] as int?) ?? 0,
        presentCount: presentCnt,
        attendanceRate:
            attRecords == 0 ? 0.0 : (presentCnt / attRecords) * 100.0,
      );
    }).toList();

    // 4. Combined Online vs Offline distribution across all operational tables
    final syncRow = (await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM users WHERE sync_state = 'synced') +
        (SELECT COUNT(*) FROM shifts WHERE sync_state = 'synced') +
        (SELECT COUNT(*) FROM attendance WHERE sync_state = 'synced') +
        (SELECT COUNT(*) FROM incidents WHERE sync_state = 'synced') AS online_cnt,
        (SELECT COUNT(*) FROM users WHERE sync_state != 'synced') +
        (SELECT COUNT(*) FROM shifts WHERE sync_state != 'synced') +
        (SELECT COUNT(*) FROM attendance WHERE sync_state != 'synced') +
        (SELECT COUNT(*) FROM incidents WHERE sync_state != 'synced') AS offline_cnt,
        (SELECT COUNT(*) FROM sync_queue WHERE status = 'pending') AS pending_queue
    ''')).first;

    final syncDistribution = SyncDistribution(
      onlineCount: (syncRow['online_cnt'] as int?) ?? 0,
      offlineCount: (syncRow['offline_cnt'] as int?) ?? 0,
      pendingQueueCount: (syncRow['pending_queue'] as int?) ?? 0,
    );

    return AdminDashboardStats(
      isOnline: isOnline,
      totalMembers: totalMembers,
      totalZones: totalZones,
      totalShifts: totalShifts,
      completedShifts: completedShifts,
      openIncidents: openIncidents,
      overallAttendanceRate: overallAttendanceRate,
      monthlyStats: monthlyStats,
      memberDuties: memberDuties,
      syncDistribution: syncDistribution,
    );
  }

  Future<void> setOnline(bool online) async {
    await _db.setSetting(AppConstants.settingIsOnline, online ? 'true' : 'false');
  }

  /// Replays all pending `sync_queue` entries and marks all offline rows synced.
  Future<int> syncAllPending() async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    var count = 0;

    await db.transaction((txn) async {
      count = Sqflite.firstIntValue(
            await txn.rawQuery("SELECT COUNT(*) FROM sync_queue WHERE status = 'pending'"),
          ) ??
          0;
      await txn.update(
        'sync_queue',
        {'status': 'synced', 'synced_at': now},
        where: 'status = ?',
        whereArgs: ['pending'],
      );
      for (final table in const ['users', 'shifts', 'attendance', 'incidents']) {
        await txn.update(
          table,
          {'sync_state': SyncState.synced.value},
          where: 'sync_state != ?',
          whereArgs: [SyncState.synced.value],
        );
      }
    });

    return count;
  }
}
