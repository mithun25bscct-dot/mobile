import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../domain/patrol_shift.dart';

/// Real SQLite scheduling & fair duty-balancing repository.
///
/// Balances patrol duties using real per-member SQLite totals for:
/// - **Total assigned shifts**
/// - **Night shifts** (`start_time >= '20:00' OR start_time < '05:00'`)
/// - **Weekend shifts** (`strftime('%w', date) IN ('0', '6')`)
/// - **Completed shifts** (`status = 'completed'`)
class ScheduleRepository {
  ScheduleRepository({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;
  int _idCounter = 0;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<bool> _isOnline() async {
    final raw = await _db.getSetting(AppConstants.settingIsOnline);
    return raw == null ? true : raw == 'true';
  }

  /// Queries per-member totals for assigned, night, weekend, and completed shifts.
  Future<List<MemberDutyBalance>> getMemberDutyBalances({
    bool includeAdmins = false,
  }) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT
        u.id,
        u.name,
        u.role,
        COALESCE(z.name, 'Unassigned') AS zone_name,
        COUNT(DISTINCT s.id) AS total_assigned,
        SUM(
          CASE
            WHEN s.id IS NOT NULL AND (s.start_time >= '20:00' OR s.start_time < '05:00')
            THEN 1 ELSE 0
          END
        ) AS night_shifts,
        SUM(
          CASE
            WHEN s.id IS NOT NULL AND strftime('%w', s.date) IN ('0', '6')
            THEN 1 ELSE 0
          END
        ) AS weekend_shifts,
        SUM(
          CASE
            WHEN s.id IS NOT NULL AND s.status = 'completed'
            THEN 1 ELSE 0
          END
        ) AS completed_shifts
      FROM users u
      LEFT JOIN zones z ON z.id = u.zone_id
      LEFT JOIN shift_members sm ON sm.member_id = u.id
      LEFT JOIN shifts s ON s.id = sm.shift_id AND s.status != 'cancelled'
      WHERE u.is_active = 1 ${includeAdmins ? '' : "AND u.role != 'admin'"}
      GROUP BY u.id
      ORDER BY u.name ASC
    ''');

    final balances = rows.map(MemberDutyBalance.fromMap).toList();
    balances.sort((a, b) {
      final byScore = a.fairnessScore.compareTo(b.fairnessScore);
      if (byScore != 0) return byScore;
      final byTotal = a.totalAssigned.compareTo(b.totalAssigned);
      if (byTotal != 0) return byTotal;
      return a.name.compareTo(b.name);
    });
    return balances;
  }

  /// Recommends the fairest [count] members for a shift on [date] at [startTime].
  Future<List<MemberDutyBalance>> recommendBalancedMembers({
    required int count,
    required String date,
    required String startTime,
  }) async {
    final balances = await getMemberDutyBalances();
    final isNight = isNightStartTime(startTime);
    final isWeekend = isWeekendDate(date);

    balances.sort((a, b) {
      final sA = a.scoreForShift(isNight: isNight, isWeekend: isWeekend);
      final sB = b.scoreForShift(isNight: isNight, isWeekend: isWeekend);
      final byScore = sA.compareTo(sB);
      if (byScore != 0) return byScore;
      if (isNight) {
        final byNight = a.nightShifts.compareTo(b.nightShifts);
        if (byNight != 0) return byNight;
      }
      if (isWeekend) {
        final byWeekend = a.weekendShifts.compareTo(b.weekendShifts);
        if (byWeekend != 0) return byWeekend;
      }
      final byTotal = a.totalAssigned.compareTo(b.totalAssigned);
      if (byTotal != 0) return byTotal;
      return a.name.compareTo(b.name);
    });

    return balances.take(count).toList();
  }

  /// Loads patrol shifts (newest first) with assigned member IDs & names.
  Future<List<PatrolShift>> getShifts({String? statusFilter}) async {
    final db = await _db.database;
    final hasFilter = statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all';

    final rows = await db.rawQuery(
      '''
      SELECT
        s.id,
        s.title,
        s.zone_id,
        COALESCE(z.name, 'Unknown Zone') AS zone_name,
        s.leader_id,
        s.date,
        s.start_time,
        s.end_time,
        s.status,
        s.notes,
        s.sync_state
      FROM shifts s
      LEFT JOIN zones z ON z.id = s.zone_id
      ${hasFilter ? 'WHERE s.status = ?' : ''}
      ORDER BY s.date DESC, s.start_time DESC
      ''',
      hasFilter ? [statusFilter] : null,
    );

    final assignmentRows = await db.rawQuery('''
      SELECT sm.shift_id, u.id AS member_id, u.name AS member_name
      FROM shift_members sm
      INNER JOIN users u ON u.id = sm.member_id
      ORDER BY u.name ASC
    ''');

    final idsByShift = <String, List<String>>{};
    final namesByShift = <String, List<String>>{};
    for (final a in assignmentRows) {
      final sid = a['shift_id'] as String;
      (idsByShift[sid] ??= []).add(a['member_id'] as String);
      (namesByShift[sid] ??= []).add(a['member_name'] as String);
    }

    return rows.map((row) {
      final sid = row['id'] as String;
      return PatrolShift(
        id: sid,
        title: row['title'] as String,
        zoneId: row['zone_id'] as String,
        zoneName: row['zone_name'] as String,
        leaderId: row['leader_id'] as String,
        date: row['date'] as String,
        startTime: row['start_time'] as String,
        endTime: row['end_time'] as String,
        status: row['status'] as String,
        notes: row['notes'] as String?,
        syncState: SyncState.fromValue(row['sync_state'] as String? ?? 'synced'),
        assignedMemberIds: idsByShift[sid] ?? const [],
        assignedMemberNames: namesByShift[sid] ?? const [],
      );
    }).toList();
  }

  /// Creates a patrol shift and assigns members inside a single SQLite transaction.
  Future<String> createShift({
    required String title,
    required String zoneId,
    required String leaderId,
    required String date,
    required String startTime,
    required String endTime,
    required List<String> memberIds,
    String status = 'scheduled',
    String? notes,
  }) async {
    final db = await _db.database;
    final online = await _isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();
    final id = _nextId('shift');

    await db.transaction((txn) async {
      await txn.insert('shifts', {
        'id': id,
        'title': title.trim(),
        'zone_id': zoneId,
        'leader_id': leaderId,
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'status': status,
        'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
        'sync_state': syncState.value,
        'created_at': now,
        'updated_at': now,
      });

      for (final mid in memberIds.toSet()) {
        await txn.insert('shift_members', {'shift_id': id, 'member_id': mid});
      }

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'shifts',
          'entity_id': id,
          'action': 'create',
          'payload_json': jsonEncode({
            'id': id,
            'title': title.trim(),
            'date': date,
            'start_time': startTime,
            'members': memberIds,
          }),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });

    return id;
  }

  /// Updates shift status (`scheduled` | `active` | `completed` | `cancelled`).
  Future<void> updateShiftStatus(String shiftId, String newStatus) async {
    final db = await _db.database;
    final online = await _isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'shifts',
        {
          'status': newStatus,
          'sync_state': syncState.value,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [shiftId],
      );

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'shifts',
          'entity_id': shiftId,
          'action': 'update_status',
          'payload_json': jsonEncode({'id': shiftId, 'status': newStatus}),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });
  }
}
