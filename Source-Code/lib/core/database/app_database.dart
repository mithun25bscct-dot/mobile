import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

/// Singleton helper for the single shared SQLite database (`community_patrol.db`).
///
/// Uses real parameterized SQLite queries, foreign keys, indexes, and
/// transactions across all modules.
class AppDatabase {
  AppDatabase._({Database? customDatabase}) : _db = customDatabase;

  static final AppDatabase instance = AppDatabase._();

  /// Creates an isolated instance backed by a test/FFI database.
  factory AppDatabase.forDatabase(Database db) => AppDatabase._(customDatabase: db);

  Database? _db;

  /// Creates the full relational schema on any newly opened SQLite database.
  static Future<void> createCoreSchema(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS zones (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT NOT NULL,
        risk_level TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        zone_id TEXT,
        phone TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        sync_state TEXT NOT NULL DEFAULT 'synced',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (zone_id) REFERENCES zones(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        action TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        queued_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_sync_queue_status ON sync_queue(status, queued_at)
    ''');
  }

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;
    final path = p.join(await getDatabasesPath(), AppConstants.databaseName);
    _db = await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async => createCoreSchema(db),
      onOpen: (db) async => createCoreSchema(db),
    );
    return _db!;
  }

  /// Reads a value from `app_settings` using a parameterized SQLite SELECT.
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  /// Writes a value to `app_settings` using a parameterized INSERT OR REPLACE.
  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSetting(String key) async {
    final db = await database;
    await db.delete(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
