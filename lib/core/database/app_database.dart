import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../features/history/domain/history_model.dart';
import 'db_bootstrap.dart';
import 'web_storage.dart';

/// Singleton managing the primary SQLite database (`shop_calculator.db`),
/// including schema creation, lossless v1–v4 migrations, and file-size inspection.
class AppDatabase {
  AppDatabase._init();

  static final AppDatabase instance = AppDatabase._init();
  static Database? _database;
  String? _dbFilePath;

  static const String historyTable = 'history';
  static const String convHistoryTable = 'conversion_history';
  static const String favoritesTable = 'favorite_conversions';
  static const String customUnitsTable = 'custom_units';
  static const String customPackagingTable = 'custom_packaging';
  static const String exchangeRatesTable = 'exchange_rates_cache';

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _database = await _initDB('shop_calculator.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final loc = await resolveDatabaseLocation(fileName);
    _dbFilePath = loc.path;
    return loc.factory.openDatabase(
      loc.path,
      options: OpenDatabaseOptions(
        version: 4,
        onConfigure: (db) => configureSqliteWal(db, includeSynchronous: true),
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $historyTable (
        id INTEGER PRIMARY KEY,
        date_key INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        expression TEXT NOT NULL,
        result_minor INTEGER NOT NULL,
        paid_minor INTEGER,
        change_minor INTEGER,
        payment_type TEXT NOT NULL DEFAULT 'cash'
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_history_date_created
      ON $historyTable (date_key DESC, created_at DESC)
    ''');

    await _createConverterTables(db);
  }

  /// Creates Unit Converter persistence tables (shared between onCreate and onUpgrade).
  Future<void> _createConverterTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $convHistoryTable (
        id INTEGER PRIMARY KEY,
        category TEXT NOT NULL,
        input_value REAL NOT NULL,
        from_unit TEXT NOT NULL,
        to_unit TEXT NOT NULL,
        result TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_conv_history_created
      ON $convHistoryTable (created_at DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $favoritesTable (
        id INTEGER PRIMARY KEY,
        category TEXT NOT NULL,
        from_unit TEXT NOT NULL,
        to_unit TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(category, from_unit, to_unit)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $customUnitsTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        symbol TEXT NOT NULL,
        category TEXT NOT NULL,
        base_unit TEXT NOT NULL,
        conversion_factor REAL NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $customPackagingTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        parent_unit TEXT NOT NULL,
        child_unit TEXT NOT NULL,
        quantity REAL NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $exchangeRatesTable (
        base_currency TEXT PRIMARY KEY,
        rates_json TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  /// Losslessly migrates v1 → v2, adds Unit Converter tables in v3,
  /// and adds payment/change columns (`paid_minor`, `change_minor`, `payment_type`) in v4.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${historyTable}_v2 (
          id INTEGER PRIMARY KEY,
          date_key INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          expression TEXT NOT NULL,
          result_minor INTEGER NOT NULL
        )
      ''');

      final oldRows = await db.query(historyTable);
      final batch = db.batch();
      for (final row in oldRows) {
        final migrated = HistoryModel.fromMap(row);
        batch.insert('${historyTable}_v2', {
          if (migrated.id != null) 'id': migrated.id,
          'date_key': migrated.dateKey,
          'created_at': migrated.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
          'expression': migrated.expression,
          'result_minor': migrated.resultMinor,
        });
      }
      await batch.commit(noResult: true);

      await db.execute('DROP TABLE IF EXISTS $historyTable');
      await db.execute('ALTER TABLE ${historyTable}_v2 RENAME TO $historyTable');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_history_date_created
        ON $historyTable (date_key DESC, created_at DESC)
      ''');
    }

    if (oldVersion < 3) {
      await _createConverterTables(db);
    }

    if (oldVersion < 4) {
      final cols = await db.rawQuery('PRAGMA table_info($historyTable)');
      final colNames = cols.map((c) => c['name'] as String?).toSet();
      if (!colNames.contains('paid_minor')) {
        await db.execute('ALTER TABLE $historyTable ADD COLUMN paid_minor INTEGER');
      }
      if (!colNames.contains('change_minor')) {
        await db.execute('ALTER TABLE $historyTable ADD COLUMN change_minor INTEGER');
      }
      if (!colNames.contains('payment_type')) {
        await db.execute(
          "ALTER TABLE $historyTable ADD COLUMN payment_type TEXT NOT NULL DEFAULT 'cash'",
        );
      }
    }
  }

  /// Inspects total database storage size in bytes.
  Future<int> getDatabaseSizeBytes() async {
    if (kIsWeb) {
      final jsonStr = WebStorage.getItem('shop_calculator_history') ?? '';
      return utf8.encode(jsonStr).length;
    }

    final db = await database;
    final pageCountRows = await db!.rawQuery('PRAGMA page_count;');
    final pageSizeRows = await db.rawQuery('PRAGMA page_size;');
    final pageCount = (pageCountRows.first.values.first as int?) ?? 0;
    final pageSize = (pageSizeRows.first.values.first as int?) ?? 0;
    final pragmaBytes = pageCount * pageSize;

    if (_dbFilePath != null && _dbFilePath != inMemoryDatabasePath) {
      final file = File(_dbFilePath!);
      if (file.existsSync()) {
        final fileBytes = file.lengthSync();
        return fileBytes > pragmaBytes ? fileBytes : pragmaBytes;
      }
    }
    return pragmaBytes;
  }

  /// Closes the database connection cleanly.
  Future<void> close() async {
    if (kIsWeb) return;
    final db = await database;
    await db?.close();
    _database = null;
    _dbFilePath = null;
  }
}
