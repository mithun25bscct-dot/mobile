import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/schedule/data/schedule_repository.dart';
import 'package:community_patrol/features/schedule/domain/patrol_shift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('ScheduleRepository duty balancer (real SQLite)', () {
    test('counts assigned, night, weekend, and completed shifts accurately', () async {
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
      final schedRepo = ScheduleRepository(database: appDb);
      await authRepo.seedDefaultsIfNeeded();

      // 2026-12-26 is Saturday (weekend). 22:00 is Night Shift.
      expect(isWeekendDate('2026-12-26'), isTrue);
      expect(isNightStartTime('22:00'), isTrue);
      expect(isWeekendDate('2026-12-28'), isFalse); // Monday
      expect(isNightStartTime('14:00'), isFalse);

      // Assign heavy night+weekend completed shift to user_member only
      final shiftId = await schedRepo.createShift(
        title: 'Weekend Night Watch',
        zoneId: 'zone_central',
        leaderId: 'user_leader',
        date: '2026-12-26',
        startTime: '22:00',
        endTime: '01:00',
        memberIds: ['user_member'],
        status: 'completed',
      );

      final balances = await schedRepo.getMemberDutyBalances();
      final memberBalance = balances.firstWhere((b) => b.memberId == 'user_member');
      final leaderBalance = balances.firstWhere((b) => b.memberId == 'user_leader');

      expect(memberBalance.totalAssigned, equals(1));
      expect(memberBalance.nightShifts, equals(1));
      expect(memberBalance.weekendShifts, equals(1));
      expect(memberBalance.completedShifts, equals(1));
      expect(memberBalance.fairnessScore, greaterThan(leaderBalance.fairnessScore));

      // Recommendation for the next weekend night shift must pick user_leader first
      final recommended = await schedRepo.recommendBalancedMembers(
        count: 1,
        date: '2026-12-27',
        startTime: '22:00',
      );
      expect(recommended.first.memberId, equals('user_leader'));

      // Completing shift offline queues sync_queue entry
      await appDb.setSetting('is_online', 'false');
      final offlineShiftId = await schedRepo.createShift(
        title: 'Weekday Morning Watch',
        zoneId: 'zone_north',
        leaderId: 'user_leader',
        date: '2026-12-28',
        startTime: '06:00',
        endTime: '09:00',
        memberIds: ['user_leader'],
      );
      await schedRepo.updateShiftStatus(offlineShiftId, 'completed');

      final pending = await authRepo.getPendingSyncCount();
      expect(pending, equals(2));
      expect(shiftId, isNotEmpty);
    });
  });
}
