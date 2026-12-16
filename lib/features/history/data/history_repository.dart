import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/web_storage.dart';
import '../../../core/utils/format_number.dart';
import '../domain/history_model.dart';

/// Repository encapsulating shopkeeper bill persistence against the `history` table
/// in `shop_calculator.db` (and Web localStorage fallback).
class HistoryRepository {
  HistoryRepository._init();

  static final HistoryRepository instance = HistoryRepository._init();

  final AppDatabase _appDb = AppDatabase.instance;
  final List<HistoryModel> _webHistory = [];
  int _webIdCounter = 1;
  bool _webInitialized = false;

  static const String _tableName = AppDatabase.historyTable;
  static const String _webHistoryKey = 'shop_calculator_history';

  Future<void> _initWebStorage() async {
    if (_webInitialized) return;
    _webInitialized = true;
    try {
      final jsonStr = WebStorage.getItem(_webHistoryKey);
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
      WebStorage.setItem(_webHistoryKey, jsonEncode(list));
    } catch (e) {
      debugPrint("Error writing web storage: $e");
    }
  }

  Future<int> insert(HistoryModel history) async {
    if (kIsWeb) {
      await _initWebStorage();
      final id = _webIdCounter++;
      final savedItem = history.copyWith(id: id);
      _webHistory.insert(0, savedItem);
      _persistWebStorage();
      return id;
    }

    final db = await _appDb.database;
    return await db!.insert(
      _tableName,
      history.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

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

    final db = await _appDb.database;
    return await db!.update(
      _tableName,
      history.toMap(),
      where: 'id = ?',
      whereArgs: [history.id],
    );
  }

  Future<bool> existsById(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.any((item) => item.id == id);
    }

    final db = await _appDb.database;
    final rows = await db!.query(
      _tableName,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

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

    final db = await _appDb.database;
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

  Future<List<HistoryModel>> getRecent(int limit) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.take(limit).toList();
    }

    final db = await _appDb.database;
    final maps = await db!.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  Future<List<HistoryModel>> getAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      return List<HistoryModel>.from(_webHistory);
    }

    final db = await _appDb.database;
    final maps = await db!.query(
      _tableName,
      orderBy: 'date_key DESC, created_at DESC, id DESC',
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  Future<List<HistoryModel>> getByDate(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.where((item) => item.dateKey == dateKey).toList();
    }

    final db = await _appDb.database;
    final maps = await db!.query(
      _tableName,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'created_at DESC, id DESC',
    );

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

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

    final db = await _appDb.database;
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

  Future<int> getDailyTotalMinor(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory
          .where((item) => item.dateKey == dateKey)
          .fold<int>(0, (sum, item) => sum + item.resultMinor);
    }

    final db = await _appDb.database;
    final rows = await db!.rawQuery(
      'SELECT COALESCE(SUM(result_minor), 0) AS total_minor FROM $_tableName WHERE date_key = ?',
      [dateKey],
    );
    return (rows.first['total_minor'] as int?) ?? 0;
  }

  Future<int> delete(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      final initialLength = _webHistory.length;
      _webHistory.removeWhere((item) => item.id == id);
      _persistWebStorage();
      return initialLength - _webHistory.length;
    }

    final db = await _appDb.database;
    return await db!.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteByDate(int dateKey) async {
    if (kIsWeb) {
      await _initWebStorage();
      final initialLength = _webHistory.length;
      _webHistory.removeWhere((item) => item.dateKey == dateKey);
      _persistWebStorage();
      return initialLength - _webHistory.length;
    }

    final db = await _appDb.database;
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

  Future<int> deleteAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      final count = _webHistory.length;
      _webHistory.clear();
      _persistWebStorage();
      return count;
    }

    final db = await _appDb.database;
    final deleted = await db!.delete(_tableName);
    if (deleted > 0) {
      await db.execute('VACUUM;');
    }
    return deleted;
  }

  Future<int> getDatabaseSizeBytes() => _appDb.getDatabaseSizeBytes();

  void clearWebCache() {
    _webHistory.clear();
    _webInitialized = false;
  }
}
