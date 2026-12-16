import 'package:intl/intl.dart';
import 'unit_definitions.dart';
import 'unit_model.dart';

/// Pure Dart conversion engine handling standard linear units, temperature,
/// inverse fuel economy, multi-level packaging chains, custom units, and currency.
class UnitConverterEngine {
  UnitConverterEngine._();

  static const double _kmPerLiterToMpgUs = 2.352145833333333;

  /// Resolves the complete ordered unit list for a [category], merging custom units
  /// and user-defined packaging rules (with cycle protection).
  /// For [UnitCategoryId.currency], when [currencyRatesFromUsd] is provided,
  /// unit codes and display order follow the fetched sheet entries dynamically.
  static List<UnitDefinition> getUnitsForCategory(
    UnitCategoryId category, {
    List<CustomUnit> customUnits = const [],
    List<CustomPackaging> customPackaging = const [],
    Map<String, double>? currencyRatesFromUsd,
  }) {
    final List<UnitDefinition> baseList;
    if (category == UnitCategoryId.currency &&
        currencyRatesFromUsd != null &&
        currencyRatesFromUsd.isNotEmpty) {
      baseList = currencyRatesFromUsd.keys
          .map(UnitDefinitions.currencyUnitForCode)
          .toList();
    } else {
      baseList = List<UnitDefinition>.from(
        UnitDefinitions.standardUnits[category] ?? const [],
      );
    }

    // Apply custom packaging definitions (overrides defaults like box/carton/pack or adds new ones)
    if (category == UnitCategoryId.packaging && customPackaging.isNotEmpty) {
      final Map<String, double> resolvedFactors = {
        for (final u in baseList) u.id.toLowerCase(): u.factorToBase,
      };
      final Map<String, CustomPackaging> pkgByParent = {
        for (final p in customPackaging) p.parentUnit.trim().toLowerCase(): p,
      };

      double? resolveFactor(String unitKey, Set<String> visiting) {
        if (visiting.contains(unitKey)) return null;
        if (pkgByParent.containsKey(unitKey)) {
          final rule = pkgByParent[unitKey]!;
          final childKey = rule.childUnit.trim().toLowerCase();
          final childFactor = resolveFactor(childKey, {...visiting, unitKey});
          if (childFactor == null || rule.quantity <= 0) return null;
          return rule.quantity * childFactor;
        }
        return resolvedFactors[unitKey];
      }

      for (final pkg in customPackaging) {
        final parentKey = pkg.parentUnit.trim().toLowerCase();
        final factor = resolveFactor(parentKey, <String>{});
        if (factor == null || factor <= 0) continue;

        final existingIdx = baseList.indexWhere((u) => u.id.toLowerCase() == parentKey);
        final updatedUnit = UnitDefinition(
          id: pkg.parentUnit.trim(),
          name: pkg.name.trim().isEmpty ? pkg.parentUnit.trim() : pkg.name.trim(),
          symbol: pkg.parentUnit.trim(),
          category: UnitCategoryId.packaging,
          factorToBase: factor,
          isCustom: true,
          note: '1 ${pkg.parentUnit} = ${formatValue(pkg.quantity)} ${pkg.childUnit}',
        );
        if (existingIdx != -1) {
          baseList[existingIdx] = updatedUnit;
        } else {
          baseList.add(updatedUnit);
        }
      }
    }

    // Merge user-defined custom units for this category
    for (final cu in customUnits) {
      if (cu.category != category.name || cu.conversionFactor <= 0) continue;
      final baseUnit = baseList.where(
        (u) => u.id.toLowerCase() == cu.baseUnit.toLowerCase() || u.symbol.toLowerCase() == cu.baseUnit.toLowerCase(),
      ).firstOrNull;
      final baseFactor = baseUnit?.factorToBase ?? 1.0;
      baseList.add(
        UnitDefinition(
          id: 'custom_${cu.id ?? cu.symbol}',
          name: cu.name,
          symbol: cu.symbol,
          category: category,
          factorToBase: cu.conversionFactor * baseFactor,
          isCustom: true,
          note: '1 ${cu.symbol} = ${formatValue(cu.conversionFactor)} ${cu.baseUnit}',
        ),
      );
    }

    return baseList;
  }

  /// Validates whether adding/updating a packaging rule would introduce a cycle or invalid quantity.
  static String? validatePackagingRule({
    required String parentUnit,
    required String childUnit,
    required double quantity,
    required List<CustomPackaging> existing,
    int? editingId,
  }) {
    final parent = parentUnit.trim().toLowerCase();
    final child = childUnit.trim().toLowerCase();
    if (parent.isEmpty || child.isEmpty) {
      return 'Parent and child unit names are required.';
    }
    if (quantity <= 0 || quantity.isNaN || quantity.isInfinite) {
      return 'Quantity must be greater than zero.';
    }
    if (parent == child) {
      return 'Parent and child units cannot be the same.';
    }

    final Map<String, String> graph = {
      for (final p in existing)
        if (p.id != editingId) p.parentUnit.trim().toLowerCase(): p.childUnit.trim().toLowerCase(),
    };
    graph[parent] = child;

    String? cursor = child;
    final visited = <String>{parent};
    while (cursor != null) {
      if (visited.contains(cursor)) {
        return 'Circular packaging rule detected ($parent → $child).';
      }
      visited.add(cursor);
      cursor = graph[cursor];
    }
    return null;
  }

  /// Converts [value] from [fromUnit] to [toUnit] within [category].
  /// Returns `null` when conversion is undefined (e.g., 0 in inverse fuel economy or missing currency rate).
  static double? convert({
    required double value,
    required UnitCategoryId category,
    required UnitDefinition fromUnit,
    required UnitDefinition toUnit,
    Map<String, double>? currencyRatesFromUsd,
  }) {
    if (value.isNaN || value.isInfinite) return null;
    if (fromUnit.id == toUnit.id) return value;

    if (category == UnitCategoryId.temperature) {
      return _convertTemperature(value, fromUnit.id, toUnit.id);
    }
    if (category == UnitCategoryId.fuelEconomy) {
      return _convertFuelEconomy(value, fromUnit.id, toUnit.id);
    }
    if (category == UnitCategoryId.currency) {
      return _convertCurrency(value, fromUnit.id, toUnit.id, currencyRatesFromUsd);
    }

    if (toUnit.factorToBase == 0) return null;
    final inBase = value * fromUnit.factorToBase;
    return inBase / toUnit.factorToBase;
  }

  /// Computes converted values for every unit in [units] for the multi-unit results panel.
  static List<ConvertedUnitResult> convertToAll({
    required double value,
    required UnitCategoryId category,
    required UnitDefinition fromUnit,
    required List<UnitDefinition> units,
    Map<String, double>? currencyRatesFromUsd,
  }) {
    return units.map((target) {
      final converted = convert(
        value: value,
        category: category,
        fromUnit: fromUnit,
        toUnit: target,
        currencyRatesFromUsd: currencyRatesFromUsd,
      );
      return ConvertedUnitResult(
        unit: target,
        value: converted,
        formattedValue: converted == null ? '—' : formatValue(converted),
      );
    }).toList();
  }

  static double _convertTemperature(double value, String fromId, String toId) {
    final double celsius;
    switch (fromId) {
      case 'F':
        celsius = (value - 32.0) * 5.0 / 9.0;
        break;
      case 'K':
        celsius = value - 273.15;
        break;
      default:
        celsius = value;
    }

    switch (toId) {
      case 'F':
        return celsius * 9.0 / 5.0 + 32.0;
      case 'K':
        return celsius + 273.15;
      default:
        return celsius;
    }
  }

  static double? _convertFuelEconomy(double value, String fromId, String toId) {
    if (value < 0) return null;
    if (fromId == 'L_100km' && value == 0) return null;

    final double kmPerLiter;
    switch (fromId) {
      case 'km_L':
        kmPerLiter = value;
        break;
      case 'L_100km':
        kmPerLiter = 100.0 / value;
        break;
      case 'mpg':
        kmPerLiter = value / _kmPerLiterToMpgUs;
        break;
      default:
        return null;
    }

    switch (toId) {
      case 'km_L':
        return kmPerLiter;
      case 'L_100km':
        return kmPerLiter == 0 ? null : 100.0 / kmPerLiter;
      case 'mpg':
        return kmPerLiter * _kmPerLiterToMpgUs;
      default:
        return null;
    }
  }

  static double? _convertCurrency(
    double value,
    String fromCode,
    String toCode,
    Map<String, double>? rates,
  ) {
    if (rates == null || rates.isEmpty) return null;
    final fromRate = rates[fromCode] ?? (fromCode == 'USD' ? 1.0 : null);
    final toRate = rates[toCode] ?? (toCode == 'USD' ? 1.0 : null);
    if (fromRate == null || toRate == null || fromRate <= 0 || toRate <= 0) {
      return null;
    }
    final inRef = value / fromRate;
    return inRef * toRate;
  }

  /// Formats floating-point conversion results cleanly with thousand commas,
  /// stripped trailing zeros, and adaptive precision for tiny/large numbers.
  static String formatValue(double? value, {int maxDecimals = 6}) {
    if (value == null || value.isNaN) return '—';
    if (value.isInfinite) return 'Too large';
    if (value == 0 || value.abs() < 1e-12) return '0';

    final absVal = value.abs();
    int decimals = maxDecimals;
    if (absVal >= 1000) {
      decimals = 4;
    } else if (absVal < 0.0001) {
      decimals = 8;
    } else if (absVal < 1) {
      decimals = 6;
    }

    final double cleaned = double.parse(value.toStringAsPrecision(12));
    if ((cleaned - cleaned.roundToDouble()).abs() < 1e-9 && cleaned.abs() < 1e15) {
      return NumberFormat('#,##0', 'en_US').format(cleaned.round());
    }

    final pattern = '#,##0.${'#' * decimals}';
    final formatted = NumberFormat(pattern, 'en_US').format(cleaned);
    return formatted == '-0' ? '0' : formatted;
  }
}
