import 'package:community_patrol/core/constants/app_constants.dart';
import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/core/validation/auth_validators.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<(AppDatabase, AuthRepository)> createRepo() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => AppDatabase.createCoreSchema(db),
      ),
    );
    final appDb = AppDatabase.forDatabase(db);
    final repo = AuthRepository(database: appDb, hashIterations: 50);
    await repo.seedDefaultsIfNeeded();
    return (appDb, repo);
  }

  group('AuthValidators', () {
    test('validates email or username format accurately', () {
      expect(AuthValidators.validateEmailOrUsername('admin@patrol.local'), isNull);
      expect(AuthValidators.validateEmailOrUsername('patrol_01'), isNull);
      expect(AuthValidators.validateEmailOrUsername('ab'), isNotNull);
      expect(AuthValidators.validateEmailOrUsername('bad email@'), isNotNull);
      expect(AuthValidators.validateEmailOrUsername(''), isNotNull);
    });

    test('validates password strength', () {
      expect(AuthValidators.validatePassword('Patrol123'), isNull);
      expect(AuthValidators.validatePassword('short1'), isNotNull);
      expect(AuthValidators.validatePassword('onlyletters'), isNotNull);
      expect(AuthValidators.validatePassword('12345678'), isNotNull);
    });
  });

  group('AuthRepository (real SQLite)', () {
    test('seeds roles with salted hashed passwords and logs in by email or username', () async {
      final (db, repo) = await createRepo();
      addTearDown(db.close);

      final admin = await repo.login(identifier: 'ADMIN', password: 'Admin#2026');
      expect(admin.role, UserRole.admin);

      final storedHash = await repo.debugGetPasswordHash(admin.id);
      expect(storedHash, isNotNull);
      expect(storedHash!.contains('Admin#2026'), isFalse);
      expect(storedHash.startsWith(r'sha256$'), isTrue);

      await repo.logout();
      expect(await repo.getCurrentUser(), isNull);

      final leader = await repo.login(
        identifier: 'leader@patrol.local',
        password: 'Leader#2026',
      );
      expect(leader.role, UserRole.leader);
      expect((await repo.getCurrentUser())?.id, equals(leader.id));
    });

    test('supports offline registration, queues sync, and syncs back online', () async {
      final (db, repo) = await createRepo();
      addTearDown(db.close);

      await repo.setOnline(false);
      final user = await repo.register(
        name: 'Alex Guard',
        username: 'alex_guard',
        email: 'alex@patrol.local',
        password: 'Password123',
        role: UserRole.member,
      );

      expect(user.syncState, SyncState.pending);
      expect(await repo.getPendingSyncCount(), equals(1));

      // Duplicate username/email rejected
      expect(
        () => repo.register(
          name: 'Alex Copy',
          username: 'alex_guard',
          email: 'other@patrol.local',
          password: 'Password123',
          role: UserRole.member,
        ),
        throwsA(isA<AuthException>()),
      );

      // Replay sync queue when online
      await repo.setOnline(true);
      final synced = await repo.syncPendingQueue();
      expect(synced, equals(1));
      expect(await repo.getPendingSyncCount(), equals(0));
      expect((await repo.getCurrentUser())?.syncState, SyncState.synced);
    });

    test('changes password with a new random salt and rejects old password', () async {
      final (db, repo) = await createRepo();
      addTearDown(db.close);

      final member = await repo.login(identifier: 'member', password: 'Member#2026');
      final oldHash = await repo.debugGetPasswordHash(member.id);

      await repo.setOnline(false);
      await repo.changePassword(
        userId: member.id,
        currentPassword: 'Member#2026',
        newPassword: 'NewMember#2027',
      );

      final newHash = await repo.debugGetPasswordHash(member.id);
      expect(newHash, isNot(equals(oldHash)));
      expect(newHash!.contains('NewMember#2027'), isFalse);
      expect(await repo.getPendingSyncCount(), equals(1));

      // Old password rejected, new password accepted
      await expectLater(
        () => repo.login(identifier: 'member', password: 'Member#2026'),
        throwsA(isA<AuthException>()),
      );
      final reAuth = await repo.login(
        identifier: 'member@patrol.local',
        password: 'NewMember#2027',
      );
      expect(reAuth.id, equals(member.id));
    });
  });
}
