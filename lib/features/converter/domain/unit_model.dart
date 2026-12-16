import 'package:flutter/material.dart';

/// Identifiers for all supported unit converter categories.
enum UnitCategoryId {
  weight,
  packaging,
  length,
  volume,
  area,
  temperature,
  time,
  speed,
  digitalStorage,
  energy,
  power,
  pressure,
  cooking,
  fuelEconomy,
  currency,
}

/// Metadata describing a conversion category.
class UnitCategory {
  final UnitCategoryId id;
  final String name;
  final String subtitle;
  final IconData icon;
  final String baseUnitSymbol;
  final bool isShopkeeperPriority;

  const UnitCategory({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.baseUnitSymbol,
    this.isShopkeeperPriority = false,
  });
}

/// Definition of an individual standard or custom unit within a category.
class UnitDefinition {
  final String id;
  final String name;
  final String symbol;
  final UnitCategoryId category;
  final double factorToBase;
  final bool isCustom;
  final String? note;

  const UnitDefinition({
    required this.id,
    required this.name,
    required this.symbol,
    required this.category,
    required this.factorToBase,
    this.isCustom = false,
    this.note,
  });
}

/// Quick-access conversion shortcut pair for shopkeepers.
class QuickConversionPair {
  final UnitCategoryId category;
  final String fromUnitId;
  final String toUnitId;
  final String label;

  const QuickConversionPair({
    required this.category,
    required this.fromUnitId,
    required this.toUnitId,
    required this.label,
  });
}

/// Single conversion result row for multi-unit breakdown view.
class ConvertedUnitResult {
  final UnitDefinition unit;
  final double? value;
  final String formattedValue;

  const ConvertedUnitResult({
    required this.unit,
    required this.value,
    required this.formattedValue,
  });
}

/// Saved conversion history record persisted in SQLite (`conversion_history`).
class ConversionHistoryItem {
  final int? id;
  final String category;
  final double inputValue;
  final String fromUnit;
  final String toUnit;
  final String result;
  final DateTime createdAt;

  const ConversionHistoryItem({
    this.id,
    required this.category,
    required this.inputValue,
    required this.fromUnit,
    required this.toUnit,
    required this.result,
    required this.createdAt,
  });

  factory ConversionHistoryItem.fromMap(Map<String, dynamic> map) {
    final secs = map['created_at'] as int? ?? 0;
    return ConversionHistoryItem(
      id: map['id'] as int?,
      category: map['category'] as String? ?? '',
      inputValue: (map['input_value'] as num?)?.toDouble() ?? 0.0,
      fromUnit: map['from_unit'] as String? ?? '',
      toUnit: map['to_unit'] as String? ?? '',
      result: map['result'] as String? ?? '0',
      createdAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category': category,
      'input_value': inputValue,
      'from_unit': fromUnit,
      'to_unit': toUnit,
      'result': result,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    };
  }
}

/// Favorite conversion pair persisted in SQLite (`favorite_conversions`).
class FavoriteConversion {
  final int? id;
  final String category;
  final String fromUnit;
  final String toUnit;
  final DateTime createdAt;

  const FavoriteConversion({
    this.id,
    required this.category,
    required this.fromUnit,
    required this.toUnit,
    required this.createdAt,
  });

  factory FavoriteConversion.fromMap(Map<String, dynamic> map) {
    final secs = map['created_at'] as int? ?? 0;
    return FavoriteConversion(
      id: map['id'] as int?,
      category: map['category'] as String? ?? '',
      fromUnit: map['from_unit'] as String? ?? '',
      toUnit: map['to_unit'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category': category,
      'from_unit': fromUnit,
      'to_unit': toUnit,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    };
  }
}

/// User-defined custom unit persisted in SQLite (`custom_units`).
class CustomUnit {
  final int? id;
  final String name;
  final String symbol;
  final String category;
  final String baseUnit;
  final double conversionFactor;
  final DateTime createdAt;

  const CustomUnit({
    this.id,
    required this.name,
    required this.symbol,
    required this.category,
    required this.baseUnit,
    required this.conversionFactor,
    required this.createdAt,
  });

  factory CustomUnit.fromMap(Map<String, dynamic> map) {
    final secs = map['created_at'] as int? ?? 0;
    return CustomUnit(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      symbol: map['symbol'] as String? ?? '',
      category: map['category'] as String? ?? '',
      baseUnit: map['base_unit'] as String? ?? '',
      conversionFactor: (map['conversion_factor'] as num?)?.toDouble() ?? 1.0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'symbol': symbol,
      'category': category,
      'base_unit': baseUnit,
      'conversion_factor': conversionFactor,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    };
  }
}

/// User-defined packaging rule (e.g., 1 box = 24 pieces, 1 carton = 12 boxes) in SQLite.
class CustomPackaging {
  final int? id;
  final String name;
  final String parentUnit;
  final String childUnit;
  final double quantity;
  final DateTime createdAt;

  const CustomPackaging({
    this.id,
    required this.name,
    required this.parentUnit,
    required this.childUnit,
    required this.quantity,
    required this.createdAt,
  });

  factory CustomPackaging.fromMap(Map<String, dynamic> map) {
    final secs = map['created_at'] as int? ?? 0;
    return CustomPackaging(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      parentUnit: map['parent_unit'] as String? ?? '',
      childUnit: map['child_unit'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'parent_unit': parentUnit,
      'child_unit': childUnit,
      'quantity': quantity,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
    };
  }
}

/// Cached exchange-rate snapshot stored locally for offline currency conversion.
class CachedExchangeRates {
  final String baseCurrency;
  final Map<String, double> rates;
  final DateTime updatedAt;
  final DateTime? sourceUpdatedAt;
  final bool isFromCache;

  const CachedExchangeRates({
    required this.baseCurrency,
    required this.rates,
    required this.updatedAt,
    this.sourceUpdatedAt,
    required this.isFromCache,
  });
}
