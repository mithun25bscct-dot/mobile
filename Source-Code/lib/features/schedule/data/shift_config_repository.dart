import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../domain/shift_slot_config.dart';

/// Real SQLite repository for Admin **Morning / Evening / Night** shift rules.
class ShiftConfigRepository {
  ShiftConfigRepository({AppDatabase? database})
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

  /// Ensures default Morning, Evening, and Night rows exist in `shift_configs`.
  Future<void> seedDefaultsIfNeeded() async {
    final db = await _db.database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM shift_configs'),
        ) ??
        0;
    if (count >= 3) return;

    final now = DateTime.now();
    final defaults = [
      ShiftSlotConfig(
        slotKey: 'morning',
        label: 'Morning Shift',
        startTime: '06:00',
        durationHours: 8,
        memberCount: 2,
        overlapAreas: const ['zone_north'],
        updatedAt: now,
      ),
      ShiftSlotConfig(
        slotKey: 'evening',
        label: 'Evening Shift',
        startTime: '14:00',
        durationHours: 8,
        memberCount: 3,
        overlapAreas: const ['zone_central'],
        updatedAt: now,
      ),
      ShiftSlotConfig(
        slotKey: 'night',
        label: 'Night Shift',
        startTime: '22:00',
        durationHours: 8,
        memberCount: 2,
        overlapAreas: const ['zone_central', 'zone_east'],
        updatedAt: now,
      ),
    ];

    await db.transaction((txn) async {
      for (final cfg in defaults) {
        await txn.insert(
          'shift_configs',
          cfg.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  /// Loads Morning, Evening, and Night configurations in display order.
  Future<List<ShiftSlotConfig>> getConfigs() async {
    await seedDefaultsIfNeeded();
    final db = await _db.database;
    final rows = await db.query('shift_configs');
    final order = {'morning': 0, 'evening': 1, 'night': 2};
    final configs = rows.map(ShiftSlotConfig.fromMap).toList()
      ..sort((a, b) => (order[a.slotKey] ?? 9).compareTo(order[b.slotKey] ?? 9));
    return configs;
  }

  /// Persists updated shift timing, duration, member count, and overlap areas.
  Future<void> saveConfig(ShiftSlotConfig config) async {
    final db = await _db.database;
    final online = await _isOnline();
    final now = DateTime.now();
    final updated = config.copyWith(updatedAt: now);

    await db.transaction((txn) async {
      await txn.insert(
        'shift_configs',
        updated.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'shift_configs',
          'entity_id': config.slotKey,
          'action': 'update',
          'payload_json': jsonEncode(updated.toMap()),
          'status': 'pending',
          'queued_at': now.toIso8601String(),
          'synced_at': null,
        });
      }
    });
  }
}
