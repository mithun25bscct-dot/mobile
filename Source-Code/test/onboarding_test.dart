import 'package:community_patrol/core/constants/app_constants.dart';
import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/core/theme/app_theme.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/auth/domain/app_user.dart';
import 'package:community_patrol/features/onboarding/data/onboarding_repository.dart';
import 'package:community_patrol/features/onboarding/presentation/onboarding_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _InMemoryOnboardingRepository extends OnboardingRepository {
  bool _completed = false;

  @override
  Future<bool> isCompleted() async => _completed;

  @override
  Future<void> markCompleted() async => _completed = true;

  @override
  Future<void> reset() async => _completed = false;
}

class _StubAuthRepository extends AuthRepository {
  @override
  Future<void> seedDefaultsIfNeeded() async {}

  @override
  Future<bool> isOnline() async => true;

  @override
  Future<int> getPendingSyncCount() async => 0;

  @override
  Future<AppUser?> getCurrentUser() async => null;
}

void main() {
  sqfliteFfiInit();

  Future<AppDatabase> createTestDb() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => AppDatabase.createCoreSchema(db),
      ),
    );
    return AppDatabase.forDatabase(db);
  }

  group('OnboardingRepository (real SQLite)', () {
    test('defaults to false and persists completion in app_settings', () async {
      final testDb = await createTestDb();
      addTearDown(testDb.close);
      final repo = OnboardingRepository(database: testDb);

      expect(await repo.isCompleted(), isFalse);

      await repo.markCompleted();
      expect(await repo.isCompleted(), isTrue);
      expect(
        await testDb.getSetting(AppConstants.settingOnboardingCompleted),
        equals('true'),
      );

      await repo.reset();
      expect(await repo.isCompleted(), isFalse);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('displays all 3 onboarding topics and saves completion on Get Started', (tester) async {
      final repo = _InMemoryOnboardingRepository();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnboardingScreen(
            onboardingRepository: repo,
            authRepository: _StubAuthRepository(),
          ),
        ),
      );

      expect(find.text('01 • COMMUNITY SAFETY'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-450, 0));
      await tester.pumpAndSettle();
      expect(find.text('02 • FAIR SCHEDULING'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-450, 0));
      await tester.pumpAndSettle();
      expect(find.text('03 • PATROL MANAGEMENT'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(await repo.isCompleted(), isTrue);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets('saves completion when Login is tapped', (tester) async {
      final repo = _InMemoryOnboardingRepository();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnboardingScreen(
            onboardingRepository: repo,
            authRepository: _StubAuthRepository(),
          ),
        ),
      );

      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(await repo.isCompleted(), isTrue);
      expect(find.text('Sign In'), findsOneWidget);
    });
  });
}
