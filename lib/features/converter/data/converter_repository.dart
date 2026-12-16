import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/web_storage.dart';
import '../domain/unit_model.dart';

/// Repository managing converter history, favorites, custom units, custom packaging,
/// and offline currency exchange-rate snapshots inside `shop_calculator.db`.
class ConverterRepository {
  ConverterRepository._init();

  static final ConverterRepository instance = ConverterRepository._init();

  final AppDatabase _appDb = AppDatabase.instance;

  final List<ConversionHistoryItem> _webConversionHistory = [];
  final List<FavoriteConversion> _webFavorites = [];
  final List<CustomUnit> _webCustomUnits = [];
  final List<CustomPackaging> _webCustomPackaging = [];
  CachedExchangeRates? _webCachedRates;
  int _webIdCounter = 1;

  static const String _convHistoryTable = AppDatabase.convHistoryTable;
  static const String _favoritesTable = AppDatabase.favoritesTable;
  static const String _customUnitsTable = AppDatabase.customUnitsTable;
  static const String _customPackagingTable = AppDatabase.customPackagingTable;
  static const String _exchangeRatesTable = AppDatabase.exchangeRatesTable;

  Future<int> insertConversionHistory(ConversionHistoryItem item) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webConversionHistory.insert(
        0,
        ConversionHistoryItem(
          id: id,
          category: item.category,
          inputValue: item.inputValue,
          fromUnit: item.fromUnit,
          toUnit: item.toUnit,
          result: item.result,
          createdAt: item.createdAt,
        ),
      );
      return id;
    }
    final db = await _appDb.database;
    return await db!.insert(_convHistoryTable, item.toMap());
  }

  Future<List<ConversionHistoryItem>> getConversionHistory({int limit = 100}) async {
    if (kIsWeb) {
      return _webConversionHistory.take(limit).toList();
    }
    final db = await _appDb.database;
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
    final db = await _appDb.database;
    return await db!.delete(_convHistoryTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearConversionHistory() async {
    if (kIsWeb) {
      final count = _webConversionHistory.length;
      _webConversionHistory.clear();
      return count;
    }
    final db = await _appDb.database;
    return await db!.delete(_convHistoryTable);
  }

  Future<List<FavoriteConversion>> getFavoriteConversions() async {
    if (kIsWeb) {
      return List<FavoriteConversion>.from(_webFavorites);
    }
    final db = await _appDb.database;
    final rows = await db!.query(_favoritesTable, orderBy: 'created_at DESC, id DESC');
    return rows.map(FavoriteConversion.fromMap).toList();
  }

  Future<void> addFavoriteConversion(FavoriteConversion fav) async {
    if (kIsWeb) {
      _webFavorites.removeWhere(
        (f) => f.category == fav.category && f.fromUnit == fav.fromUnit && f.toUnit == fav.toUnit,
      );
      _webFavorites.insert(
        0,
        FavoriteConversion(
          id: _webIdCounter++,
          category: fav.category,
          fromUnit: fav.fromUnit,
          toUnit: fav.toUnit,
          createdAt: fav.createdAt,
        ),
      );
      return;
    }
    final db = await _appDb.database;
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
    final db = await _appDb.database;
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
    final db = await _appDb.database;
    final rows = await db!.query(_customUnitsTable, orderBy: 'created_at DESC, id DESC');
    return rows.map(CustomUnit.fromMap).toList();
  }

  Future<int> insertCustomUnit(CustomUnit unit) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webCustomUnits.insert(
        0,
        CustomUnit(
          id: id,
          name: unit.name,
          symbol: unit.symbol,
          category: unit.category,
          baseUnit: unit.baseUnit,
          conversionFactor: unit.conversionFactor,
          createdAt: unit.createdAt,
        ),
      );
      return id;
    }
    final db = await _appDb.database;
    return await db!.insert(_customUnitsTable, unit.toMap());
  }

  Future<int> deleteCustomUnit(int id) async {
    if (kIsWeb) {
      final before = _webCustomUnits.length;
      _webCustomUnits.removeWhere((u) => u.id == id);
      return before - _webCustomUnits.length;
    }
    final db = await _appDb.database;
    return await db!.delete(_customUnitsTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CustomPackaging>> getCustomPackaging() async {
    if (kIsWeb) {
      return List<CustomPackaging>.from(_webCustomPackaging);
    }
    final db = await _appDb.database;
    final rows = await db!.query(_customPackagingTable, orderBy: 'id ASC');
    return rows.map(CustomPackaging.fromMap).toList();
  }

  Future<int> insertCustomPackaging(CustomPackaging pkg) async {
    if (kIsWeb) {
      final id = _webIdCounter++;
      _webCustomPackaging.add(
        CustomPackaging(
          id: id,
          name: pkg.name,
          parentUnit: pkg.parentUnit,
          childUnit: pkg.childUnit,
          quantity: pkg.quantity,
          createdAt: pkg.createdAt,
        ),
      );
      return id;
    }
    final db = await _appDb.database;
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
    final db = await _appDb.database;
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
    final db = await _appDb.database;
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
          'order': rates.keys.toList(),
          'updated_at': updatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
          if (sourceUpdatedAt != null)
            'source_updated_at': sourceUpdatedAt.toUtc().millisecondsSinceEpoch ~/ 1000,
        }),
      );
      return;
    }
    final db = await _appDb.database;
    final payload = jsonEncode({
      'rates': rates,
      'order': rates.keys.toList(),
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

  Map<String, double> _orderedRatesMap(
    Map<String, dynamic> rawRates,
    dynamic rawOrder,
  ) {
    final Map<String, double> ordered = {};
    if (rawOrder is List) {
      for (final item in rawOrder) {
        final key = item.toString();
        final val = rawRates[key];
        if (val is num) {
          ordered[key] = val.toDouble();
        }
      }
    }
    for (final entry in rawRates.entries) {
      if (!ordered.containsKey(entry.key) && entry.value is num) {
        ordered[entry.key] = (entry.value as num).toDouble();
      }
    }
    return ordered;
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
      final ratesMap = _orderedRatesMap(
        decoded['rates'] as Map<String, dynamic>,
        decoded['order'],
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

    final db = await _appDb.database;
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
    dynamic rawOrder;
    DateTime? sourceUpdatedAt;
    if (decoded['rates'] is Map<String, dynamic>) {
      rawRates = decoded['rates'] as Map<String, dynamic>;
      rawOrder = decoded['order'];
      final sourceSecs = decoded['source_updated_at'] as int?;
      if (sourceSecs != null) {
        sourceUpdatedAt =
            DateTime.fromMillisecondsSinceEpoch(sourceSecs * 1000, isUtc: true).toLocal();
      }
    } else {
      rawRates = decoded;
    }
    final ratesMap = _orderedRatesMap(rawRates, rawOrder);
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
    final db = await _appDb.database;
    await db!.delete(_exchangeRatesTable);
  }

  void clearWebCache() {
    _webConversionHistory.clear();
    _webFavorites.clear();
    _webCustomUnits.clear();
    _webCustomPackaging.clear();
    _webCachedRates = null;
  }
}
