import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/security/password_hasher.dart';
import '../../../core/validation/auth_validators.dart';
import '../domain/app_user.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Real SQLite repository handling offline & online registration, login,
/// logout, password changes, role checks, and `sync_queue` outbox writes.
///
/// Plaintext passwords are NEVER persisted — every password is hashed with a
/// unique random per-user salt via [PasswordHasher].
class AuthRepository {
  AuthRepository({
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

  /// Idempotently seeds starter zones and role accounts on first launch.
  Future<void> seedDefaultsIfNeeded() async {
    final alreadySeeded = await _db.getSetting(AppConstants.settingSeededV1);
    if (alreadySeeded == 'true') return;

    final db = await _db.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // Seed 3 neighborhood zones
      final zones = [
        {
          'id': 'zone_north',
          'name': 'North Sector',
          'description': 'Residential avenues & school perimeter',
          'risk_level': 'medium',
          'created_at': now,
        },
        {
          'id': 'zone_central',
          'name': 'Central Plaza',
          'description': 'Market square, bus stop & main crossings',
          'risk_level': 'high',
          'created_at': now,
        },
        {
          'id': 'zone_east',
          'name': 'East Park',
          'description': 'Walking trails, park gates & lighting strip',
          'risk_level': 'low',
          'created_at': now,
        },
      ];

      for (final z in zones) {
        await txn.insert('zones', z, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // Seed 3 starter accounts (each with its own unique salted SHA-256 hash)
      final starterUsers = [
        {
          'id': 'user_admin',
          'name': 'Aarav Nair',
          'username': 'admin',
          'email': 'admin@patrol.local',
          'password_hash': PasswordHasher.hashPassword(
            'Admin#2026',
            iterations: hashIterations,
          ),
          'role': UserRole.admin.value,
          'zone_id': 'zone_central',
          'phone': '+91 98765 00001',
          'is_active': 1,
          'sync_state': SyncState.synced.value,
          'created_at': now,
          'updated_at': now,
        },
        {
          'id': 'user_leader',
          'name': 'Meera Krishnan',
          'username': 'leader',
          'email': 'leader@patrol.local',
          'password_hash': PasswordHasher.hashPassword(
            'Leader#2026',
            iterations: hashIterations,
          ),
          'role': UserRole.leader.value,
          'zone_id': 'zone_north',
          'phone': '+91 98765 00002',
          'is_active': 1,
          'sync_state': SyncState.synced.value,
          'created_at': now,
          'updated_at': now,
        },
        {
          'id': 'user_member',
          'name': 'Karthik Raj',
          'username': 'member',
          'email': 'member@patrol.local',
          'password_hash': PasswordHasher.hashPassword(
            'Member#2026',
            iterations: hashIterations,
          ),
          'role': UserRole.member.value,
          'zone_id': 'zone_east',
          'phone': '+91 98765 00003',
          'is_active': 1,
          'sync_state': SyncState.synced.value,
          'created_at': now,
          'updated_at': now,
        },
      ];

      for (final u in starterUsers) {
        await txn.insert('users', u, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      await txn.insert(
        'app_settings',
        {'key': AppConstants.settingIsOnline, 'value': 'true'},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await txn.insert(
        'app_settings',
        {'key': AppConstants.settingSeededV1, 'value': 'true'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<bool> isOnline() async {
    final raw = await _db.getSetting(AppConstants.settingIsOnline);
    return raw == null ? true : raw == 'true';
  }

  Future<void> setOnline(bool online) async {
    await _db.setSetting(AppConstants.settingIsOnline, online ? 'true' : 'false');
  }

  /// Registers a new user locally in SQLite (works both online and offline).
  Future<AppUser> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required UserRole role,
    String? phone,
    String? zoneId,
  }) async {
    final nameErr = AuthValidators.validateName(name);
    if (nameErr != null) throw AuthException(nameErr);
    final usernameErr = AuthValidators.validateUsername(username);
    if (usernameErr != null) throw AuthException(usernameErr);
    final emailErr = AuthValidators.validateEmail(email);
    if (emailErr != null) throw AuthException(emailErr);
    final passwordErr = AuthValidators.validatePassword(password);
    if (passwordErr != null) throw AuthException(passwordErr);
    final phoneErr = AuthValidators.validatePhone(phone);
    if (phoneErr != null) throw AuthException(phoneErr);

    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    final online = await isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();
    final id = _nextId('user');
    final passwordHash = PasswordHasher.hashPassword(
      password,
      iterations: hashIterations,
    );

    final db = await _db.database;

    final existing = await db.query(
      'users',
      columns: ['username', 'email'],
      where: 'LOWER(email) = ? OR LOWER(username) = ?',
      whereArgs: [normalizedEmail, normalizedUsername],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final row = existing.first;
      if ((row['email'] as String).toLowerCase() == normalizedEmail) {
        throw const AuthException('An account with this email already exists.');
      }
      throw const AuthException('This username is already taken.');
    }

    final userRow = {
      'id': id,
      'name': name.trim(),
      'username': normalizedUsername,
      'email': normalizedEmail,
      'password_hash': passwordHash,
      'role': role.value,
      'zone_id': zoneId,
      'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim(),
      'is_active': 1,
      'sync_state': syncState.value,
      'created_at': now,
      'updated_at': now,
    };

    await db.transaction((txn) async {
      await txn.insert('users', userRow);

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'users',
          'entity_id': id,
          'action': 'create',
          'payload_json': jsonEncode({
            'id': id,
            'name': userRow['name'],
            'username': normalizedUsername,
            'email': normalizedEmail,
            'role': role.value,
          }),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }

      await txn.insert(
        'app_settings',
        {'key': AppConstants.settingSessionUserId, 'value': id},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });

    return AppUser.fromMap(userRow);
  }

  /// Authenticates using either email or username against salted SHA-256 hash.
  Future<AppUser> login({
    required String identifier,
    required String password,
  }) async {
    final idErr = AuthValidators.validateEmailOrUsername(identifier);
    if (idErr != null) throw AuthException(idErr);
    if (password.isEmpty) throw const AuthException('Password is required.');

    final normalized = identifier.trim().toLowerCase();
    final db = await _db.database;

    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ? OR LOWER(username) = ?',
      whereArgs: [normalized, normalized],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw const AuthException('Invalid email/username or password.');
    }

    final row = rows.first;
    final storedHash = row['password_hash'] as String;
    if (!PasswordHasher.verifyPassword(password, storedHash)) {
      throw const AuthException('Invalid email/username or password.');
    }
    if ((row['is_active'] as int? ?? 1) != 1) {
      throw const AuthException('This account is deactivated. Contact Admin.');
    }

    final userId = row['id'] as String;
    await _db.setSetting(AppConstants.settingSessionUserId, userId);
    return AppUser.fromMap(row);
  }

  /// Clears the persisted session user from SQLite.
  Future<void> logout() async {
    await _db.deleteSetting(AppConstants.settingSessionUserId);
  }

  /// Restores the currently signed-in user from SQLite if a session exists.
  Future<AppUser?> getCurrentUser() async {
    final userId = await _db.getSetting(AppConstants.settingSessionUserId);
    if (userId == null || userId.isEmpty) return null;

    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  /// Verifies [currentPassword], generates a brand-new random salt, and updates
  /// `users.password_hash` (plus queues a sync entry when offline).
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty) {
      throw const AuthException('Enter your current password.');
    }
    final newPassErr = AuthValidators.validatePassword(newPassword);
    if (newPassErr != null) throw AuthException(newPassErr);
    if (currentPassword == newPassword) {
      throw const AuthException('New password must be different from current password.');
    }

    final db = await _db.database;
    final rows = await db.query(
      'users',
      columns: ['id', 'password_hash'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) throw const AuthException('User account not found.');

    final existingHash = rows.first['password_hash'] as String;
    if (!PasswordHasher.verifyPassword(currentPassword, existingHash)) {
      throw const AuthException('Current password is incorrect.');
    }

    final online = await isOnline();
    final syncState = online ? SyncState.synced : SyncState.pending;
    final now = DateTime.now().toIso8601String();
    final newHash = PasswordHasher.hashPassword(
      newPassword,
      iterations: hashIterations,
    );

    await db.transaction((txn) async {
      await txn.update(
        'users',
        {
          'password_hash': newHash,
          'sync_state': syncState.value,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      if (!online) {
        await txn.insert('sync_queue', {
          'id': _nextId('sync'),
          'entity_type': 'users',
          'entity_id': userId,
          'action': 'password_change',
          'payload_json': jsonEncode({'user_id': userId, 'updated_at': now}),
          'status': 'pending',
          'queued_at': now,
          'synced_at': null,
        });
      }
    });
  }

  /// Counts pending offline mutations using a real SQLite COUNT(*) query.
  Future<int> getPendingSyncCount() async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM sync_queue WHERE status = 'pending'",
    );
    return (rows.first['cnt'] as int?) ?? 0;
  }

  /// Replays pending `sync_queue` items locally inside a single SQLite transaction.
  Future<int> syncPendingQueue() async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    var syncedCount = 0;

    await db.transaction((txn) async {
      final pending = await txn.query(
        'sync_queue',
        where: 'status = ?',
        whereArgs: ['pending'],
        orderBy: 'queued_at ASC',
      );
      for (final item in pending) {
        final entityType = item['entity_type'] as String;
        final entityId = item['entity_id'] as String;
        if (entityType == 'users') {
          await txn.update(
            'users',
            {'sync_state': SyncState.synced.value, 'updated_at': now},
            where: 'id = ?',
            whereArgs: [entityId],
          );
        }
        await txn.update(
          'sync_queue',
          {'status': 'synced', 'synced_at': now},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
        syncedCount += 1;
      }
    });

    return syncedCount;
  }

  /// Returns stored `password_hash` strictly for unit-test verification.
  Future<String?> debugGetPasswordHash(String userId) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      columns: ['password_hash'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['password_hash'] as String;
  }
}
