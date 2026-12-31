import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

/// Singleton helper for the single shared SQLite database (`community_patrol.db`).
///
/// Full relational schema creation, foreign keys, indexes, and transactional
/// helpers are implemented in Milestone M1.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;
    final path = p.join(await getDatabasesPath(), AppConstants.databaseName);
    _db = await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        // Full 9-table schema will be wired in M1.
      },
    );
    return _db!;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
