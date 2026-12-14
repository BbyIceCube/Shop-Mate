import 'dart:convert';
import 'dart:io' show Platform, Directory, File;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/history_model.dart';
import '../models/unit_model.dart';
import '../utils/format_number.dart';
import 'web_storage.dart';

/// Database helper singleton managing local storage for shop calculations.
/// - Android & iOS: Native SQLite database in sandbox
/// - Windows & Desktop: Permanent SQLite database in AppData
/// - Web: Permanent browser localStorage repository
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  String? _dbFilePath;

  // Web storage repository fallback
  final List<HistoryModel> _webHistory = [];
  final List<ConversionHistoryItem> _webConversionHistory = [];
  final List<FavoriteConversion> _webFavorites = [];
  final List<CustomUnit> _webCustomUnits = [];
  final List<CustomPackaging> _webCustomPackaging = [];
  CachedExchangeRates? _webCachedRates;
  int _webIdCounter = 1;
  bool _webInitialized = false;

  DatabaseHelper._init();

  static const String _tableName = 'history';
  static const String _convHistoryTable = 'conversion_history';
  static const String _favoritesTable = 'favorite_conversions';
  static const String _customUnitsTable = 'custom_units';
  static const String _customPackagingTable = 'custom_packaging';
  static const String _exchangeRatesTable = 'exchange_rates_cache';

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _database = await _initDB('shop_calculator.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final DatabaseFactory factory;
    final String path;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      // Desktop platforms: Initialize FFI and store in AppData for permanent persistence
      sqfliteFfiInit();
      factory = Platform.environment.containsKey('FLUTTER_TEST')
          ? databaseFactoryFfiNoIsolate
          : databaseFactoryFfi;

      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        path = inMemoryDatabasePath;
      } else if (Platform.isWindows) {
        final localAppData = Platform.environment['LOCALAPPDATA'] ?? '.';
        final dir = Directory(p.join(localAppData, 'ShopCalculator'));
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        path = p.join(dir.path, filePath);
      } else {
        final dbPath = await factory.getDatabasesPath();
        path = p.join(dbPath, filePath);
      }
    } else {
      // Mobile platforms (Android, iOS): use native sqflite plugin factory
      factory = databaseFactorySqflitePlugin;
      final dbPath = await factory.getDatabasesPath();
      path = p.join(dbPath, filePath);
    }

    _dbFilePath = path;

    return await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
        onConfigure: _onConfigure,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onConfigure(Database db) async {
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        // Android SQLite throws on execSQL for PRAGMA journal_mode (it returns a row),
        // so rawQuery must be used here instead of execute.
        await db.rawQuery('PRAGMA journal_mode = WAL;');
        await db.execute('PRAGMA synchronous = NORMAL;');
      } catch (e) {
        debugPrint('Database PRAGMA configuration warning: $e');
      }
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tableName (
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
      ON $_tableName (date_key DESC, created_at DESC)
    ''');

    await _createConverterTables(db);
  }

  /// Creates Unit Converter persistence tables (shared between onCreate and onUpgrade).
  Future<void> _createConverterTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_convHistoryTable (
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
      ON $_convHistoryTable (created_at DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_favoritesTable (
        id INTEGER PRIMARY KEY,
        category TEXT NOT NULL,
        from_unit TEXT NOT NULL,
        to_unit TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(category, from_unit, to_unit)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_customUnitsTable (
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
      CREATE TABLE IF NOT EXISTS $_customPackagingTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        parent_unit TEXT NOT NULL,
        child_unit TEXT NOT NULL,
        quantity REAL NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_exchangeRatesTable (
        base_currency TEXT PRIMARY KEY,
        rates_json TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  /// Losslessly migrates v1 → v2, adds Unit Converter tables in v3,
  /// and adds payment/change columns (`paid_minor`, `change_minor`, `payment_type`) in v4.
  /// Note: sqflite already wraps onUpgrade in a transaction, so do not nest
  /// transactions or call VACUUM inside onUpgrade.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${_tableName}_v2 (
          id INTEGER PRIMARY KEY,
          date_key INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          expression TEXT NOT NULL,
          result_minor INTEGER NOT NULL
        )
      ''');

      final oldRows = await db.query(_tableName);
      final batch = db.batch();
      for (final row in oldRows) {
        final migrated = HistoryModel.fromMap(row);
        batch.insert('${_tableName}_v2', {
          if (migrated.id != null) 'id': migrated.id,
          'date_key': migrated.dateKey,
          'created_at': migrated.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
          'expression': migrated.expression,
          'result_minor': migrated.resultMinor,
        });
      }
      await batch.commit(noResult: true);

      await db.execute('DROP TABLE IF EXISTS $_tableName');
      await db.execute('ALTER TABLE ${_tableName}_v2 RENAME TO $_tableName');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_history_date_created
        ON $_tableName (date_key DESC, created_at DESC)
      ''');
    }

    if (oldVersion < 3) {
      await _createConverterTables(db);
    }

    if (oldVersion < 4) {
      final cols = await db.rawQuery('PRAGMA table_info($_tableName)');
      final colNames = cols.map((c) => c['name'] as String?).toSet();
      if (!colNames.contains('paid_minor')) {
        await db.execute('ALTER TABLE $_tableName ADD COLUMN paid_minor INTEGER');
      }
      if (!colNames.contains('change_minor')) {
        await db.execute('ALTER TABLE $_tableName ADD COLUMN change_minor INTEGER');
      }
      if (!colNames.contains('payment_type')) {
        await db.execute("ALTER TABLE $_tableName ADD COLUMN payment_type TEXT NOT NULL DEFAULT 'cash'");
      }
    }
  }

  Future<void> _initWebStorage() async {
    if (_webInitialized) return;
    _webInitialized = true;
    try {
      final jsonStr = WebStorage.getItem('shop_calculator_history');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonStr);
        _webHistory.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            _webHistory.add(HistoryModel.fromMap(item));
          }
        }
        if (_webHistory.isNotEmpty) {
          int maxId = 0;
          for (final item in _webHistory) {
            if (item.id != null && item.id! > maxId) {
              maxId = item.id!;
            }
          }
          _webIdCounter = maxId + 1;
        }
      }
    } catch (e) {
      debugPrint("Error reading web storage: $e");
    }
  }

  void _persistWebStorage() {
    try {
      final list = _webHistory.map((e) => e.toMap()).toList();
      WebStorage.setItem('shop_calculator_history', jsonEncode(list));
    } catch (e) {
      debugPrint("Error writing web storage: $e");
    }
  }

  /// Inserts a new calculation into database and returns the generated id.
  Future<int> insert(HistoryModel history) async {
    if (kIsWeb) {
      await _initWebStorage();
      final id = _webIdCounter++;
      final savedItem = history.copyWith(id: id);
      _webHistory.insert(0, savedItem);
      _persistWebStorage();
      return id;
    }

    final db = await database;
    return await db!.insert(
      _tableName,
      history.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates an existing calculation record in place by its [HistoryModel.id].
  Future<int> update(HistoryModel history) async {
    if (history.id == null) {
      return await insert(history);
    }

    if (kIsWeb) {
      await _initWebStorage();
      final index = _webHistory.indexWhere((item) => item.id == history.id);
      if (index != -1) {
        _webHistory[index] = history;
        _persistWebStorage();
        return 1;
      }
      return 0;
    }

    final db = await database;
    return await db!.update(
      _tableName,
      history.toMap(),
      where: 'id = ?',
      whereArgs: [history.id],
    );
  }

  /// Returns `true` if a calculation record with [id] still exists in storage.
  Future<bool> existsById(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.any((item) => item.id == id);
    }

    final db = await database;
    final rows = await db!.query(
      _tableName,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Inserts multiple calculation records in a single transaction batch.
  Future<void> insertBatch(List<HistoryModel> items) async {
    if (items.isEmpty) return;

    if (kIsWeb) {
      await _initWebStorage();
      for (final item in items) {
        final id = _webIdCounter++;
        _webHistory.insert(0, item.copyWith(id: id));
      }
      _persistWebStorage();
      return;
    }

    final db = await database;
    await db!.transaction((txn) async {
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          _tableName,
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Retrieves the latest [limit] completed calculations (used for quick display bar).
  Future<List<HistoryModel>> getRecent(int limit) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.take(limit).toList();
    }

    final db = await database;
    final maps = await db!.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  /// Retrieves all calculation history ordered newest first.
  Future<List<HistoryModel>> getAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      return List<HistoryModel>.from(_webHistory);
    }

    final db = await database;
    final maps = await db!.query(
      _tableName,
      orderBy: 'date_key DESC, created_at DESC, id DESC',
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  /// Retrieves all calculations for a specific [dateKey] (`YYYYMMDD`).
  Future<List<HistoryModel>> getByDate(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.where((item) => item.dateKey == dateKey).toList();
    }

    final db = await database;
    final maps = await db!.query(
      _tableName,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'created_at DESC, id DESC',
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  /// Retrieves daily sales summaries computed directly in SQLite via SUM() and COUNT().
  Future<List<DailySummary>> getDailySummaries() async {
    if (kIsWeb) {
      await _initWebStorage();
      final Map<int, List<HistoryModel>> grouped = {};
      for (final item in _webHistory) {
        grouped.putIfAbsent(item.dateKey, () => []).add(item);
      }
      final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
      return keys.map((key) {
        final items = grouped[key]!;
        var totalMinor = 0;
        for (final item in items) {
          totalMinor += item.resultMinor;
        }
        return DailySummary(
          dateKey: key,
          date: FormatNumber.dateTimeFromDateKey(key),
          saleCount: items.length,
          totalMinor: totalMinor,
        );
      }).toList();
    }

    final db = await database;
    final rows = await db!.rawQuery('''
      SELECT
        date_key,
        COUNT(*) AS sale_count,
        COALESCE(SUM(result_minor), 0) AS total_minor
      FROM $_tableName
      GROUP BY date_key
      ORDER BY date_key DESC
    ''');

    return rows.map((row) {
      final dateKey = row['date_key'] as int;
      return DailySummary(
        dateKey: dateKey,
        date: FormatNumber.dateTimeFromDateKey(dateKey),
        saleCount: (row['sale_count'] as int?) ?? 0,
        totalMinor: (row['total_minor'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Retrieves the exact daily total in minor units (× 100) for a given [dateKey].
  Future<int> getDailyTotalMinor(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory
          .where((item) => item.dateKey == dateKey)
          .fold<int>(0, (sum, item) => sum + item.resultMinor);
    }

    final db = await database;
    final rows = await db!.rawQuery(
      'SELECT COALESCE(SUM(result_minor), 0) AS total_minor FROM $_tableName WHERE date_key = ?',
      [dateKey],
    );
    return (rows.first['total_minor'] as int?) ?? 0;
  }

  /// Deletes a single history record by [id].
  Future<int> delete(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      final initialLength = _webHistory.length;
      _webHistory.removeWhere((item) => item.id == id);
      _persistWebStorage();
      return initialLength - _webHistory.length;
    }

    final db = await database;
    return await db!.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes all history records for a specific [dateKey] (`YYYYMMDD`) and reclaims space.
  Future<int> deleteByDate(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      final initialLength = _webHistory.length;
      _webHistory.removeWhere((item) => item.dateKey == dateKey);
      _persistWebStorage();
      return initialLength - _webHistory.length;
    }

    final db = await database;
    final deleted = await db!.delete(
      _tableName,
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
    if (deleted > 0) {
      await db.execute('VACUUM;');
    }
    return deleted;
  }

  /// Deletes all history records and reclaims disk space via VACUUM.
  Future<int> deleteAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      final count = _webHistory.length;
      _webHistory.clear();
      _persistWebStorage();
      return count;
    }

    final db = await database;
    final deleted = await db!.delete(_tableName);
    if (deleted > 0) {
      await db.execute('VACUUM;');
    }
    return deleted;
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

  // ==================== Unit Converter Persistence ====================

  Future<int> insertConversionHistory(ConversionHistoryItem item) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webConversionHistory.insert(0, ConversionHistoryItem(
        id: id,
        category: item.category,
        inputValue: item.inputValue,
        fromUnit: item.fromUnit,
        toUnit: item.toUnit,
        result: item.result,
        createdAt: item.createdAt,
      ));
      return id;
    }
    final db = await database;
    return await db!.insert(_convHistoryTable, item.toMap());
  }

  Future<List<ConversionHistoryItem>> getConversionHistory({int limit = 100}) async {
    if (kIsWeb) {
      return _webConversionHistory.take(limit).toList();
    }
    final db = await database;
    final rows = await db!.query(
      _convHistoryTable,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(ConversionHistoryItem.fromMap).toList();
  }

  Future<int> deleteConversionHistory(int id) async {
    if (kIsWeb) {
      final before = _webConversionHistory.length;
      _webConversionHistory.removeWhere((e) => e.id == id);
      return before - _webConversionHistory.length;
    }
    final db = await database;
    return await db!.delete(_convHistoryTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearConversionHistory() async {
    if (kIsWeb) {
      final count = _webConversionHistory.length;
      _webConversionHistory.clear();
      return count;
    }
    final db = await database;
    return await db!.delete(_convHistoryTable);
  }

  Future<List<FavoriteConversion>> getFavoriteConversions() async {
    if (kIsWeb) {
      return List<FavoriteConversion>.from(_webFavorites);
    }
    final db = await database;
    final rows = await db!.query(_favoritesTable, orderBy: 'created_at DESC, id DESC');
    return rows.map(FavoriteConversion.fromMap).toList();
  }

  Future<void> addFavoriteConversion(FavoriteConversion fav) async {
    if (kIsWeb) {
      _webFavorites.removeWhere(
        (f) => f.category == fav.category && f.fromUnit == fav.fromUnit && f.toUnit == fav.toUnit,
      );
      _webFavorites.insert(0, FavoriteConversion(
        id: _webIdCounter++,
        category: fav.category,
        fromUnit: fav.fromUnit,
        toUnit: fav.toUnit,
        createdAt: fav.createdAt,
      ));
      return;
    }
    final db = await database;
    await db!.insert(
      _favoritesTable,
      fav.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeFavoriteConversion({
    required String category,
    required String fromUnit,
    required String toUnit,
  }) async {
    if (kIsWeb) {
      _webFavorites.removeWhere(
        (f) => f.category == category && f.fromUnit == fromUnit && f.toUnit == toUnit,
      );
      return;
    }
    final db = await database;
    await db!.delete(
      _favoritesTable,
      where: 'category = ? AND from_unit = ? AND to_unit = ?',
      whereArgs: [category, fromUnit, toUnit],
    );
  }

  Future<List<CustomUnit>> getCustomUnits() async {
    if (kIsWeb) {
      return List<CustomUnit>.from(_webCustomUnits);
    }
    final db = await database;
    final rows = await db!.query(_customUnitsTable, orderBy: 'created_at DESC, id DESC');
    return rows.map(CustomUnit.fromMap).toList();
  }

  Future<int> insertCustomUnit(CustomUnit unit) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webCustomUnits.insert(0, CustomUnit(
        id: id,
        name: unit.name,
        symbol: unit.symbol,
        category: unit.category,
        baseUnit: unit.baseUnit,
        conversionFactor: unit.conversionFactor,
        createdAt: unit.createdAt,
      ));
      return id;
    }
    final db = await database;
    return await db!.insert(_customUnitsTable, unit.toMap());
  }

  Future<int> deleteCustomUnit(int id) async {
    if (kIsWeb) {
      final before = _webCustomUnits.length;
      _webCustomUnits.removeWhere((u) => u.id == id);
      return before - _webCustomUnits.length;
    }
    final db = await database;
    return await db!.delete(_customUnitsTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CustomPackaging>> getCustomPackaging() async {
    if (kIsWeb) {
      return List<CustomPackaging>.from(_webCustomPackaging);
    }
    final db = await database;
    final rows = await db!.query(_customPackagingTable, orderBy: 'id ASC');
    return rows.map(CustomPackaging.fromMap).toList();
  }

  Future<int> insertCustomPackaging(CustomPackaging pkg) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webCustomPackaging.add(CustomPackaging(
        id: id,
        name: pkg.name,
        parentUnit: pkg.parentUnit,
        childUnit: pkg.childUnit,
        quantity: pkg.quantity,
        createdAt: pkg.createdAt,
      ));
      return id;
    }
    final db = await database;
    return await db!.insert(_customPackagingTable, pkg.toMap());
  }

  Future<int> updateCustomPackaging(CustomPackaging pkg) async {
    if (pkg.id == null) return await insertCustomPackaging(pkg);
    if (kIsWeb) {
      final idx = _webCustomPackaging.indexWhere((p) => p.id == pkg.id);
      if (idx != -1) {
        _webCustomPackaging[idx] = pkg;
        return 1;
      }
      return 0;
    }
    final db = await database;
    return await db!.update(
      _customPackagingTable,
      pkg.toMap(),
      where: 'id = ?',
      whereArgs: [pkg.id],
    );
  }

  Future<int> deleteCustomPackaging(int id) async {
    if (kIsWeb) {
      final before = _webCustomPackaging.length;
      _webCustomPackaging.removeWhere((p) => p.id == id);
      return before - _webCustomPackaging.length;
    }
    final db = await database;
    return await db!.delete(_customPackagingTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveExchangeRates({
    required String baseCurrency,
    required Map<String, double> rates,
    required DateTime updatedAt,
    DateTime? sourceUpdatedAt,
  }) async {
    if (kIsWeb) {
      _webCachedRates = CachedExchangeRates(
        baseCurrency: baseCurrency,
        rates: rates,
        updatedAt: updatedAt,
        sourceUpdatedAt: sourceUpdatedAt,
        isFromCache: false,
      );
      WebStorage.setItem(
        'shop_calculator_rates_$baseCurrency',
        jsonEncode({
          'rates': rates,
          'updated_at': updatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
          if (sourceUpdatedAt != null)
            'source_updated_at': sourceUpdatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
        }),
      );
      return;
    }
    final db = await database;
    final payload = jsonEncode({
      'rates': rates,
      if (sourceUpdatedAt != null)
        'source_updated_at': sourceUpdatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    });
    await db!.insert(
      _exchangeRatesTable,
      {
        'base_currency': baseCurrency,
        'rates_json': payload,
        'updated_at': updatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<CachedExchangeRates?> getCachedExchangeRates(String baseCurrency) async {
    if (kIsWeb) {
      if (_webCachedRates != null) {
        return CachedExchangeRates(
          baseCurrency: _webCachedRates!.baseCurrency,
          rates: _webCachedRates!.rates,
          updatedAt: _webCachedRates!.updatedAt,
          sourceUpdatedAt: _webCachedRates!.sourceUpdatedAt,
          isFromCache: true,
        );
      }
      final raw = WebStorage.getItem('shop_calculator_rates_$baseCurrency');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final ratesMap = (decoded['rates'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      );
      final secs = decoded['updated_at'] as int? ?? 0;
      final sourceSecs = decoded['source_updated_at'] as int?;
      return CachedExchangeRates(
        baseCurrency: baseCurrency,
        rates: ratesMap,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
        sourceUpdatedAt: sourceSecs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(sourceSecs * 1000, isUtc: true).toLocal(),
        isFromCache: true,
      );
    }

    final db = await database;
    final rows = await db!.query(
      _exchangeRatesTable,
      where: 'base_currency = ?',
      whereArgs: [baseCurrency],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final decoded = jsonDecode(row['rates_json'] as String) as Map<String, dynamic>;
    final Map<String, dynamic> rawRates;
    DateTime? sourceUpdatedAt;
    if (decoded['rates'] is Map<String, dynamic>) {
      rawRates = decoded['rates'] as Map<String, dynamic>;
      final sourceSecs = decoded['source_updated_at'] as int?;
      if (sourceSecs != null) {
        sourceUpdatedAt =
            DateTime.fromMillisecondsSinceEpoch(sourceSecs * 1000, isUtc: true).toLocal();
      }
    } else {
      rawRates = decoded;
    }
    final ratesMap = rawRates.map((k, v) => MapEntry(k, (v as num).toDouble()));
    final secs = row['updated_at'] as int? ?? 0;
    return CachedExchangeRates(
      baseCurrency: baseCurrency,
      rates: ratesMap,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
      sourceUpdatedAt: sourceUpdatedAt,
      isFromCache: true,
    );
  }

  Future<void> clearExchangeRates() async {
    _webCachedRates = null;
    if (kIsWeb) {
      WebStorage.removeItem('shop_calculator_rates_USD');
      return;
    }
    final db = await database;
    await db!.delete(_exchangeRatesTable);
  }

  /// Closes database connection.
  Future<void> close() async {
    if (kIsWeb) {
      _webHistory.clear();
      _webConversionHistory.clear();
      _webFavorites.clear();
      _webCustomUnits.clear();
      _webCustomPackaging.clear();
      _webInitialized = false;
      return;
    }
    final db = await database;
    db?.close();
    _database = null;
    _dbFilePath = null;
  }
}
