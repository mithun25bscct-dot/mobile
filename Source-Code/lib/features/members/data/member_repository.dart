import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/security/password_hasher.dart';
import '../../../core/validation/auth_validators.dart';
import '../domain/member_profile.dart';

class MemberException implements Exception {
  const MemberException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Real SQLite CRUD & search repository for Member Management.
///
/// Shares the single `community_patrol.db` database, stores only salted
/// SHA-256 password hashes, and queues mutations in `sync_queue` when offline.
class MemberRepository {
  MemberRepository({
    AppDatabase? database,
    this.hashIterations = PasswordHasher.defaultIterations,
  }) : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;
  final int hashIterations;

  int _idCounter = 0;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<bool> _isOnline() async {
    final raw = await _db.getSetting(AppConstants.settingIsOnline);
    return raw == null ? true : raw == 'true';
  }

  /// Loads available patrol zones/areas from SQLite `zones`.
  Future<List<PatrolZoneOption>> getZones() async {
    final db = await _db.database;
    final rows = await db.query('zones', orderBy: 'name ASC');
    return rows.map(PatrolZoneOption.fromMap).toList();
  }

  /// Lists/searches members by **name**, **ID**, **username**, or **area (zone)**.
  Future<List<MemberProfile>> searchMembers({String query = ''}) async {
    final db = await _db.database;
    final trimmed = query.trim();

    final hasQuery = trimmed.isNotEmpty;
    final pattern = '%$trimmed%';

    final rows = await db.rawQuery(
      '''
      SELECT
        u.id,
        u.name,
        u.username,
        u.email,
        u.role,
        u.zone_id,
        COALESCE(z.name, 'Unassigned') AS zone_name,
        u.phone,
        u.is_active,
        u.sync_state,
        u.created_at,
        u.updated_at,
        COUNT(DISTINCT sm.shift_id) AS assigned_shifts,
        COUNT(DISTINCT CASE WHEN s.status = 'completed' THEN s.id END) AS completed_shifts,
        COUNT(DISTINCT CASE WHEN a.status IN ('present','late','onDuty') THEN a.id END) AS present_cnt,
        COUNT(DISTINCT a.id) AS att_records
      FROM users u
      LEFT JOIN zones z ON z.id = u.zone_id
      LEFT JOIN shift_members sm ON sm.member_id = u.id
      LEFT JOIN shifts s ON s.id = sm.shift_id
      LEFT JOIN attendance a ON a.member_id = u.id AND a.shift_id = sm.shift_id
      ${hasQuery ? "WHERE u.name LIKE ? OR u.id LIKE ? OR u.username LIKE ? OR COALESCE(z.name, '') LIKE ?" : ''}
      GROUP BY u.id
      ORDER BY u.name ASC
      ''',
      hasQuery ? [pattern, pattern, pattern, pattern] : null,
    );

    return rows.map(MemberProfile.fromMap).toList();
  }

  /// Loads a single member profile with duty stats from SQLite.
  Future<MemberProfile?> getMemberById(String id) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        u.id,
        u.name,
        u.username,
        u.email,
        u.role,
        u.zone_id,
        COALESCE(z.name, 'Unassigned') AS zone_name,
        u.phone,
        u.is_active,
        u.sync_state,
        u.created_at,
        u.updated_at,
        COUNT(DISTINCT sm.shift_id) AS assigned_shifts,
        COUNT(DISTINCT CASE WHEN s.status = 'completed' THEN s.id END) AS completed_shifts,
        COUNT(DISTINCT CASE WHEN a.status IN ('present','late','onDuty') THEN a.id END) AS present_cnt,
        COUNT(DISTINCT a.id) AS att_records
      FROM users u
      LEFT JOIN zones z ON z.id = u.zone_id
      LEFT JOIN shift_members sm ON sm.member_id = u.id
      LEFT JOIN shifts s ON s.id = sm.shift_id
      LEFT JOIN attendance a ON a.member_id = u.id AND a.shift_id = sm.shift_id
      WHERE u.id = ?
      GROUP BY u.id
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return MemberProfile.fromMap(rows.first);
  }

  /// Adds a new member with salted SHA-256 password hash inside a SQLite transaction.
  Future<MemberProfile> addMember({
    required String name,
    required String username,
    required String email,
    required String password,
    required UserRole role,
    String? zoneId,
    String? phone,
    bool isActive = true,
  }) async {
    final nameErr = AuthValidators.validateName(name);
    if (nameErr != null) throw MemberException(nameErr);
    final usernameErr = AuthValidators.validateUsername(username);
    if (usernameErr != null) throw MemberException(usernameErr);
    final emailErr = AuthValidators.validateEmail(email);
    if (emailErr != null) throw MemberException(emailErr);
    final passErr = AuthValidators.validatePassword(password);
    if (passErr != null) throw MemberException(passErr);
    final phoneErr = AuthValidators.validatePhone(phone);
    if (phoneErr != null) throw MemberException(phoneErr);

    final db = await _db.database;
    final normUsername = username.trim().toLowerCase();
    final normEmail = email.trim().toLowerCase();

    final duplicate = await db.query(
      'users',
      columns: ['email', 'username'],
      where: 'LOWER(email) = ? OR LOWER(username) = ?',
      whereArgs: [normEmail, normUsername],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      if ((duplicate.first['email'] as String).toLowerCase() == normEmail) {
        throw const MemberException('Email is already registered.');
      }
      throw const MemberException('Username is already taken.');
    }

    final id = _nextId('user');
    final online = await _isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();
    final hash = PasswordHasher.hashPassword(password, iterations: hashIterations);

    await db.transaction((txn) async {
      await txn.insert('users', {
        'id': id,
        'name': name.trim(),
        'username': normUsername,
        'email': normEmail,
        'password_hash': hash,
        'role': role.value,
        'zone_id': zoneId,
        'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim(),
        'is_active': isActive ? 1 : 0,
        'sync_state': syncState.value,
        'created_at': now,
        'updated_at': now,
      });

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'users',
          'entity_id': id,
          'action': 'create',
          'payload_json': jsonEncode({'id': id, 'name': name.trim(), 'role': role.value}),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });

    return (await getMemberById(id))!;
  }

  /// Updates an existing member record (does not overwrite password hash).
  Future<MemberProfile> updateMember({
    required String id,
    required String name,
    required String username,
    required String email,
    required UserRole role,
    String? zoneId,
    String? phone,
    bool isActive = true,
  }) async {
    final nameErr = AuthValidators.validateName(name);
    if (nameErr != null) throw MemberException(nameErr);
    final usernameErr = AuthValidators.validateUsername(username);
    if (usernameErr != null) throw MemberException(usernameErr);
    final emailErr = AuthValidators.validateEmail(email);
    if (emailErr != null) throw MemberException(emailErr);
    final phoneErr = AuthValidators.validatePhone(phone);
    if (phoneErr != null) throw MemberException(phoneErr);

    final db = await _db.database;
    final normUsername = username.trim().toLowerCase();
    final normEmail = email.trim().toLowerCase();

    final duplicate = await db.query(
      'users',
      columns: ['id', 'email', 'username'],
      where: '(LOWER(email) = ? OR LOWER(username) = ?) AND id != ?',
      whereArgs: [normEmail, normUsername, id],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      if ((duplicate.first['email'] as String).toLowerCase() == normEmail) {
        throw const MemberException('Email is already used by another member.');
      }
      throw const MemberException('Username is already used by another member.');
    }

    final online = await _isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final count = await txn.update(
        'users',
        {
          'name': name.trim(),
          'username': normUsername,
          'email': normEmail,
          'role': role.value,
          'zone_id': zoneId,
          'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim(),
          'is_active': isActive ? 1 : 0,
          'sync_state': syncState.value,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) throw const MemberException('Member not found.');

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'users',
          'entity_id': id,
          'action': 'update',
          'payload_json': jsonEncode({'id': id, 'name': name.trim(), 'role': role.value}),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });

    return (await getMemberById(id))!;
  }

  /// Deletes a member inside a SQLite transaction (plus queues deletion when offline).
  Future<void> deleteMember(String id) async {
    final db = await _db.database;
    final online = await _isOnline();
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final count = await txn.delete('users', where: 'id = ?', whereArgs: [id]);
      if (count == 0) throw const MemberException('Member not found.');

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'users',
          'entity_id': id,
          'action': 'delete',
          'payload_json': jsonEncode({'id': id}),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });
  }
}
