import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/schedule/data/shift_config_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('ShiftConfigRepository (real SQLite)', () {
    test('seeds Morning, Evening, Night defaults and persists custom rules & overlaps', () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) => AppDatabase.createCoreSchema(db),
        ),
      );
      final appDb = AppDatabase.forDatabase(db);
      addTearDown(appDb.close);

      final authRepo = AuthRepository(database: appDb, hashIterations: 50);
      final repo = ShiftConfigRepository(database: appDb);
      await authRepo.seedDefaultsIfNeeded();

      final defaults = await repo.getConfigs();
      expect(defaults.map((c) => c.slotKey).toList(), ['morning', 'evening', 'night']);
      expect(defaults[2].startTime, equals('22:00'));
      expect(defaults[2].endTime, equals('06:00')); // overnight wraparound

      // Save customized night shift offline
      await appDb.setSetting('is_online', 'false');
      await repo.saveConfig(
        defaults[2].copyWith(
          startTime: '21:30',
          durationHours: 6,
          memberCount: 4,
          overlapAreas: const ['zone_north', 'zone_central', 'zone_east'],
        ),
      );

      final reloaded = await repo.getConfigs();
      final night = reloaded.firstWhere((c) => c.slotKey == 'night');
      expect(night.startTime, equals('21:30'));
      expect(night.endTime, equals('03:30'));
      expect(night.durationHours, equals(6));
      expect(night.memberCount, equals(4));
      expect(night.overlapAreas, ['zone_north', 'zone_central', 'zone_east']);
      expect(await authRepo.getPendingSyncCount(), equals(1));
    });
  });
}
