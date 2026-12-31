import 'package:community_patrol/core/constants/app_constants.dart';
import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/core/theme/app_theme.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/auth/domain/app_user.dart';
import 'package:community_patrol/features/dashboard/data/dashboard_repository.dart';
import 'package:community_patrol/features/dashboard/domain/dashboard_stats.dart';
import 'package:community_patrol/features/dashboard/presentation/admin_dashboard_screen.dart';
import 'package:community_patrol/shared/widgets/patrol_charts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _StubDashboardRepository extends DashboardRepository {
  @override
  Future<void> seedOperationalDataIfNeeded({int hashIterations = 100}) async {}

  @override
  Future<AdminDashboardStats> loadAdminStats() async => const AdminDashboardStats(
        isOnline: true,
        totalMembers: 5,
        totalZones: 3,
        totalShifts: 34,
        completedShifts: 32,
        openIncidents: 2,
        overallAttendanceRate: 91.5,
        monthlyStats: [
          MonthlyDutyStat(
            monthKey: '2026-10',
            monthLabel: 'Oct',
            onlineCount: 6,
            offlineCount: 2,
            completedShifts: 8,
            scheduledShifts: 0,
            attendanceRate: 90,
          ),
          MonthlyDutyStat(
            monthKey: '2026-11',
            monthLabel: 'Nov',
            onlineCount: 7,
            offlineCount: 3,
            completedShifts: 10,
            scheduledShifts: 0,
            attendanceRate: 93,
          ),
        ],
        memberDuties: [
          MemberDutySummary(
            memberId: 'm1',
            name: 'Karthik Raj',
            username: 'member',
            role: UserRole.member,
            zoneName: 'East Park',
            assignedShifts: 12,
            completedShifts: 11,
            presentCount: 11,
            attendanceRate: 100,
          ),
        ],
        syncDistribution: SyncDistribution(
          onlineCount: 40,
          offlineCount: 10,
          pendingQueueCount: 4,
        ),
      );
}

class _StubAuthRepo extends AuthRepository {
  @override
  Future<void> seedDefaultsIfNeeded() async {}
}

void main() {
  sqfliteFfiInit();

  group('DashboardRepository (real SQLite)', () {
    test('aggregates monthly stats, member duties, and offline/online counts', () async {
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
      final dashRepo = DashboardRepository(database: appDb);

      await authRepo.seedDefaultsIfNeeded();
      await dashRepo.seedOperationalDataIfNeeded(hashIterations: 50);

      final stats = await dashRepo.loadAdminStats();
      expect(stats.totalMembers, greaterThanOrEqualTo(5));
      expect(stats.totalZones, equals(3));
      expect(stats.totalShifts, equals(34));
      expect(stats.monthlyStats.length, equals(4));
      expect(stats.memberDuties, isNotEmpty);
      expect(stats.syncDistribution.onlineCount, greaterThan(0));
      expect(stats.syncDistribution.offlineCount, greaterThan(0));
      expect(stats.syncDistribution.pendingQueueCount, equals(10));

      // Sync all pending offline items via real SQLite transaction
      final synced = await dashRepo.syncAllPending();
      expect(synced, equals(10));

      final after = await dashRepo.loadAdminStats();
      expect(after.syncDistribution.offlineCount, equals(0));
      expect(after.syncDistribution.pendingQueueCount, equals(0));
    });
  });

  group('AdminDashboardScreen widget', () {
    testWidgets('renders KPIs, Bar Chart, Pie Chart, Monthly Stats, and Member Duty Roster', (tester) async {
      final adminUser = AppUser(
        id: 'user_admin',
        name: 'Aarav Nair',
        username: 'admin',
        email: 'admin@patrol.local',
        role: UserRole.admin,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: AdminDashboardScreen(
            user: adminUser,
            authRepository: _StubAuthRepo(),
            dashboardRepository: _StubDashboardRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Dashboard'), findsOneWidget);
      expect(find.text('Active Members'), findsOneWidget);
      expect(find.text('Shifts Completed'), findsOneWidget);
      expect(find.byType(OfflineOnlineBarChart), findsOneWidget);
      expect(find.text('Online vs Offline Shifts (Monthly)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(OfflineOnlinePieChart),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(OfflineOnlinePieChart), findsOneWidget);
      expect(find.text('Online vs Offline Data Distribution'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Karthik Raj'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Karthik Raj'), findsOneWidget);
    });
  });
}
