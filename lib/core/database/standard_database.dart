import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'db_bootstrap.dart';

/// Dedicated SQLite database connection for the standalone Calculator mode
/// (`standard_calculator.db`), completely isolated from `shop_calculator.db`.
class StandardDatabase {
  StandardDatabase._init();

  static final StandardDatabase instance = StandardDatabase._init();
  static Database? _database;
  static Future<Database>? _initFuture;

  static const String tableName = 'standard_history';

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _initFuture ??= _initDB('standard_calculator.db');
    _database = await _initFuture;
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final loc = await resolveDatabaseLocation(fileName);
    return loc.factory.openDatabase(
      loc.path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: !Platform.environment.containsKey('FLUTTER_TEST'),
        onConfigure: (db) => configureSqliteWal(db),
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $tableName (
              id INTEGER PRIMARY KEY,
              created_at INTEGER NOT NULL,
              expression TEXT NOT NULL,
              result TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_standard_history_created
            ON $tableName (created_at DESC, id DESC)
          ''');
        },
      ),
    );
  }

  Future<void> close() async {
    if (kIsWeb) return;
    final db = await database;
    await db?.close();
    _database = null;
    _initFuture = null;
  }
}
