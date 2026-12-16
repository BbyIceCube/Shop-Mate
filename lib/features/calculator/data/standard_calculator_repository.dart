import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import '../../../core/database/standard_database.dart';
import '../../../core/database/web_storage.dart';
import '../../history/domain/history_model.dart';

/// Repository managing calculation history for standalone Calculator mode
/// inside `standard_calculator.db` (and Web localStorage fallback).
class StandardCalculatorRepository {
  StandardCalculatorRepository._init();

  static final StandardCalculatorRepository instance = StandardCalculatorRepository._init();

  final StandardDatabase _standardDb = StandardDatabase.instance;
  final List<HistoryModel> _webHistory = [];
  int _webIdCounter = 1;
  bool _webInitialized = false;

  static const String _tableName = StandardDatabase.tableName;
  static const String _webStorageKey = 'standard_calculator_history';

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

  Future<int> insert(HistoryModel item) async {
    if (kIsWeb) {
      await _initWebStorage();
      final id = _webIdCounter++;
      _webHistory.insert(0, item.copyWith(id: id));
      _persistWebStorage();
      return id;
    }
    final db = await _standardDb.database;
    if (db == null) return -1;
    final secs = item.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
    return await db.insert(_tableName, {
      'created_at': secs,
      'expression': item.expression,
      'result': item.result,
    });
  }

  Future<List<HistoryModel>> getRecent(int limit) async {
    if (kIsWeb) {
      await _initWebStorage();
      return _webHistory.take(limit).toList();
    }
    final db = await _standardDb.database;
    if (db == null) return [];
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(_mapRow).toList();
  }

  Future<List<HistoryModel>> getAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      return List<HistoryModel>.from(_webHistory);
    }
    final db = await _standardDb.database;
    if (db == null) return [];
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(_mapRow).toList();
  }

  Future<int> deleteOne(int id) async {
    if (kIsWeb) {
      await _initWebStorage();
      _webHistory.removeWhere((e) => e.id == id);
      _persistWebStorage();
      return 1;
    }
    final db = await _standardDb.database;
    if (db == null) return 0;
    return await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    if (kIsWeb) {
      await _initWebStorage();
      _webHistory.clear();
      _persistWebStorage();
      return;
    }
    final db = await _standardDb.database;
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
    await _standardDb.close();
  }
}
