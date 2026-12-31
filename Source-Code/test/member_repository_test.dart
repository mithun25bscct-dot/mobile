import 'package:community_patrol/core/constants/app_constants.dart';
import 'package:community_patrol/core/database/app_database.dart';
import 'package:community_patrol/core/theme/app_theme.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/members/data/member_repository.dart';
import 'package:community_patrol/features/members/domain/member_profile.dart';
import 'package:community_patrol/features/members/presentation/members_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _InMemoryMemberRepository extends MemberRepository {
  final List<MemberProfile> _items = [
    MemberProfile(
      id: 'user_member',
      name: 'Karthik Raj',
      username: 'member',
      email: 'member@patrol.local',
      role: UserRole.member,
      zoneId: 'zone_east',
      zoneName: 'East Park',
      assignedShifts: 6,
      completedShifts: 5,
      presentCount: 5,
      attendanceRate: 100,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<PatrolZoneOption>> getZones() async => const [
        PatrolZoneOption(id: 'zone_east', name: 'East Park', riskLevel: 'low'),
      ];

  @override
  Future<List<MemberProfile>> searchMembers({String query = ''}) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List.of(_items);
    return _items
        .where(
          (m) =>
              m.name.toLowerCase().contains(q) ||
              m.id.toLowerCase().contains(q) ||
              m.zoneName.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<void> deleteMember(String id) async {
    _items.removeWhere((m) => m.id == id);
  }
}

void main() {
  sqfliteFfiInit();

  group('MemberRepository (real SQLite)', () {
    test('supports add (salted), edit, search by name/id/area, and delete', () async {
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
      final repo = MemberRepository(database: appDb, hashIterations: 50);
      await authRepo.seedDefaultsIfNeeded();

      // Add member
      final added = await repo.addMember(
        name: 'Vikram Sen',
        username: 'vikram_s',
        email: 'vikram@patrol.local',
        password: 'Password#1',
        role: UserRole.member,
        zoneId: 'zone_east',
        phone: '+91 90000 11111',
      );
      expect(added.zoneName, equals('East Park'));

      // Verify password is salted hash, never plaintext
      final hash = await authRepo.debugGetPasswordHash(added.id);
      expect(hash, isNotNull);
      expect(hash!.contains('Password#1'), isFalse);
      expect(hash.startsWith(r'sha256$'), isTrue);

      // Search by name, ID, and area
      expect((await repo.searchMembers(query: 'Vikram')).length, equals(1));
      expect((await repo.searchMembers(query: added.id)).length, equals(1));
      expect(
        (await repo.searchMembers(query: 'East Park')).any((m) => m.id == added.id),
        isTrue,
      );

      // Edit member
      final updated = await repo.updateMember(
        id: added.id,
        name: 'Vikram Kumar',
        username: 'vikram_s',
        email: 'vikram@patrol.local',
        role: UserRole.leader,
        zoneId: 'zone_north',
        phone: '+91 90000 22222',
      );
      expect(updated.name, equals('Vikram Kumar'));
      expect(updated.role, equals(UserRole.leader));
      expect(updated.zoneName, equals('North Sector'));

      // Delete member
      await repo.deleteMember(added.id);
      expect(await repo.getMemberById(added.id), isNull);
    });
  });

  group('MembersScreen widget', () {
    testWidgets('searches members and deletes with confirmation dialog', (tester) async {
      final repo = _InMemoryMemberRepository();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MembersScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Karthik Raj'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Member?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Karthik Raj'), findsNothing);
      expect(find.text('No matching members'), findsOneWidget);
    });
  });
}
