import 'dart:convert';
import 'dart:io' show Platform, Directory;
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/history_model.dart';
import 'web_storage.dart';

/// Separate SQLite database helper dedicated solely to the standalone Calculator mode
/// (`standard_calculator.db`), completely isolated from ShopMate's `shop_calculator.db`.
class StandardDatabaseHelper {
  static final StandardDatabaseHelper instance = StandardDatabaseHelper._init();
  static Database? _database;
  static Future<Database>? _initFuture;

  static const String _dbFileName = 'standard_calculator.db';
  static const String _tableName = 'standard_history';
  static const String _webStorageKey = 'standard_calculator_history';

  final List<HistoryModel> _webHistory = [];
  int _webIdCounter = 1;
  bool _webInitialized = false;

  StandardDatabaseHelper._init();

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _initFuture ??= _initDB(_dbFileName);
    _database = await _initFuture;
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final DatabaseFactory factory;
    final String path;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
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
      factory = databaseFactorySqflitePlugin;
      final dbPath = await factory.getDatabasesPath();
      path = p.join(dbPath, filePath);
    }

    return await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: !Platform.environment.containsKey('FLUTTER_TEST'),
        onConfigure: (db) async {
          if (!Platform.environment.containsKey('FLUTTER_TEST')) {
            try {
              await db.rawQuery('PRAGMA journal_mode=WAL;');
            } catch (e) {
              debugPrint('StandardDatabase WAL setup note: $e');
            }
          }
        },
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $_tableName (
              id INTEGER PRIMARY KEY,
              created_at INTEGER NOT NULL,
              expression TEXT NOT NULL,
              result TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_standard_history_created
            ON $_tableName (created_at DESC, id DESC)
          ''');
        },
      ),
    );
  }

  Future<void> _initWebStorage() async {
    if (_webInitialized) return;
    _webInitialized = true;
    try {
      final jsonStr = WebStorage.getItem(_webStorageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonStr);
        _webHistory.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final secs = (item['created_at'] as num?)?.toInt() ?? 0;
            _webHistory.add(
              HistoryModel(
                id: item['id'] as int?,
                expression: item['expression'] as String? ?? '',
                result: item['result'] as String? ?? '0',
                createdAt:
                    DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
              ),
            );
          }
        }
        if (_webHistory.isNotEmpty) {
          var maxId = 0;
          for (final item in _webHistory) {
            if (item.id != null && item.id! > maxId) {
              maxId = item.id!;
            }
          }
          _webIdCounter = maxId + 1;
        }
      }
    } catch (e) {
      debugPrint('Error reading standard calculator web storage: $e');
    }
  }

  void _persistWebStorage() {
    try {
      final list = _webHistory
          .map((e) => {
                'id': e.id,
                'created_at': e.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
                'expression': e.expression,
                'result': e.result,
              })
          .toList();
      WebStorage.setItem(_webStorageKey, jsonEncode(list));
    } catch (e) {
      debugPrint('Error writing standard calculator web storage: $e');
    }
  }

  /// Inserts a calculation into `standard_calculator.db` and returns its id.
  Future<int> insert(HistoryModel item) async {
    if (kIsWeb) {
      await _initWebStorage();
      final id = _webIdCounter++;
      _webHistory.insert(0, item.copyWith(id: id));
      _persistWebStorage();
      return id;
    }
    final db = await database;
    if (db == null) return -1;
    final secs = item.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
    return await db.insert(_tableName, {
      'created_at': secs,
      'expression': item.expression,
      'result': item.result,
    });
  }

  /// Fetches up to [limit] most recent calculations ordered newest first.
  Future<List<HistoryModel>> getRecent(int limit) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.take(limit).toList();
    }
    final db = await database;
    if (db == null) return [];
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(_mapRow).toList();
  }

  /// Fetches all calculations ordered newest first.
  Future<List<HistoryModel>> getAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      return List<HistoryModel>.from(_webHistory);
    }
    final db = await database;
    if (db == null) return [];
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(_mapRow).toList();
  }

  /// Deletes a single record by [id].
  Future<int> deleteOne(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      _webHistory.removeWhere((e) => e.id == id);
      _persistWebStorage();
      return 1;
    }
    final db = await database;
    if (db == null) return 0;
    return await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes all records from `standard_calculator.db`.
  Future<void> deleteAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      _webHistory.clear();
      _persistWebStorage();
      return;
    }
    final db = await database;
    if (db == null) return;
    await db.delete(_tableName);
  }

  HistoryModel _mapRow(Map<String, dynamic> row) {
    final secs = row['created_at'] as int? ?? 0;
    return HistoryModel(
      id: row['id'] as int?,
      expression: row['expression'] as String? ?? '',
      result: row['result'] as String? ?? '0',
      createdAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
    );
  }

  Future<void> close() async {
    if (kIsWeb) {
      _webHistory.clear();
      _webInitialized = false;
      return;
    }
    final db = await database;
    await db?.close();
    _database = null;
    _initFuture = null;
  }
}
