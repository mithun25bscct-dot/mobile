import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

/// Singleton helper for the single shared SQLite database (`community_patrol.db`).
///
/// Uses real parameterized SQLite queries across all modules.
class AppDatabase {
  AppDatabase._({Database? customDatabase}) : _db = customDatabase;

  static final AppDatabase instance = AppDatabase._();

  /// Creates an isolated instance backed by a test/FFI database.
  factory AppDatabase.forDatabase(Database db) => AppDatabase._(customDatabase: db);

  Database? _db;

  /// Creates the core schema on any newly opened SQLite database.
  static Future<void> createCoreSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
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

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
