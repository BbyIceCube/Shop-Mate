import 'package:flutter/material.dart';
import 'unit_model.dart';

/// Bundled standard categories, unit definitions, and shopkeeper quick pairs.
/// Standard unit definitions are kept in memory here (not duplicated in SQLite).
class UnitDefinitions {
  UnitDefinitions._();

  static const List<UnitCategory> categories = [
    UnitCategory(
      id: UnitCategoryId.weight,
      name: 'Weight',
      subtitle: 'kg · lb · PeikThar',
      icon: Icons.scale_rounded,
      baseUnitSymbol: 'g',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.packaging,
      name: 'Packaging',
      subtitle: 'pcs · dozen · box',
      icon: Icons.inventory_2_rounded,
      baseUnitSymbol: 'pcs',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.currency,
      name: 'Currency',
      subtitle: 'USD · THB · MMK',
      icon: Icons.currency_exchange_rounded,
      baseUnitSymbol: 'USD',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.volume,
      name: 'Volume',
      subtitle: 'L · mL · gal',
      icon: Icons.local_drink_rounded,
      baseUnitSymbol: 'L',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.length,
      name: 'Length',
      subtitle: 'm · cm · ft',
      icon: Icons.straighten_rounded,
      baseUnitSymbol: 'm',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.cooking,
      name: 'Cooking',
      subtitle: 'tsp · tbsp · cup',
      icon: Icons.restaurant_rounded,
      baseUnitSymbol: 'mL',
      isShopkeeperPriority: true,
    ),
    UnitCategory(
      id: UnitCategoryId.area,
      name: 'Area',
      subtitle: 'm² · ft² · Acre',
      icon: Icons.crop_square_rounded,
      baseUnitSymbol: 'm²',
    ),
    UnitCategory(
      id: UnitCategoryId.temperature,
      name: 'Temperature',
      subtitle: '°C · °F · K',
      icon: Icons.thermostat_rounded,
      baseUnitSymbol: '°C',
    ),
    UnitCategory(
      id: UnitCategoryId.time,
      name: 'Time',
      subtitle: 's · min · hr',
      icon: Icons.schedule_rounded,
      baseUnitSymbol: 's',
    ),
    UnitCategory(
      id: UnitCategoryId.speed,
      name: 'Speed',
      subtitle: 'km/h · mph · m/s',
      icon: Icons.speed_rounded,
      baseUnitSymbol: 'm/s',
    ),
    UnitCategory(
      id: UnitCategoryId.digitalStorage,
      name: 'Storage',
      subtitle: 'MB · GB · GiB',
      icon: Icons.sd_storage_rounded,
      baseUnitSymbol: 'B',
    ),
    UnitCategory(
      id: UnitCategoryId.energy,
      name: 'Energy',
      subtitle: 'J · kcal · kWh',
      icon: Icons.bolt_rounded,
      baseUnitSymbol: 'J',
    ),
    UnitCategory(
      id: UnitCategoryId.power,
      name: 'Power',
      subtitle: 'W · kW · hp',
      icon: Icons.power_rounded,
      baseUnitSymbol: 'W',
    ),
    UnitCategory(
      id: UnitCategoryId.pressure,
      name: 'Pressure',
      subtitle: 'bar · PSI · atm',
      icon: Icons.compress_rounded,
      baseUnitSymbol: 'Pa',
    ),
    UnitCategory(
      id: UnitCategoryId.fuelEconomy,
      name: 'Fuel',
      subtitle: 'km/L · MPG',
      icon: Icons.local_gas_station_rounded,
      baseUnitSymbol: 'km/L',
    ),
  ];

  static const List<QuickConversionPair> quickPairs = [
    QuickConversionPair(
      category: UnitCategoryId.weight,
      fromUnitId: 'kg',
      toUnitId: 'g',
      label: 'kg ↔ g',
    ),
    QuickConversionPair(
      category: UnitCategoryId.weight,
      fromUnitId: 'lb',
      toUnitId: 'kg',
      label: 'lb ↔ kg',
    ),
    QuickConversionPair(
      category: UnitCategoryId.weight,
      fromUnitId: 'pt',
      toUnitId: 'kg',
      label: 'pt ↔ kg',
    ),
    QuickConversionPair(
      category: UnitCategoryId.volume,
      fromUnitId: 'L',
      toUnitId: 'mL',
      label: 'L ↔ mL',
    ),
    QuickConversionPair(
      category: UnitCategoryId.length,
      fromUnitId: 'm',
      toUnitId: 'cm',
      label: 'm ↔ cm',
    ),
    QuickConversionPair(
      category: UnitCategoryId.packaging,
      fromUnitId: 'dozen',
      toUnitId: 'pcs',
      label: 'dozen ↔ pcs',
    ),
    QuickConversionPair(
      category: UnitCategoryId.packaging,
      fromUnitId: 'box',
      toUnitId: 'pcs',
      label: 'box ↔ pcs',
    ),
  ];

  static UnitCategory getCategory(UnitCategoryId id) {
    return categories.firstWhere((c) => c.id == id);
  }

  static UnitCategory? categoryFromName(String name) {
    for (final c in categories) {
      if (c.id.name == name) return c;
    }
    return null;
  }

  static const Map<String, String> knownCurrencyNames = {
    'MMK': 'Myanmar Kyat',
    'USD': 'US Dollar',
    'THB': 'Thai Baht (Thailand)',
    'SGD': 'Singapore Dollar',
    'CNY': 'Chinese Yuan (China)',
    'JPY': 'Japanese Yen (Japan)',
    'MYR': 'Malaysian Ringgit',
    'GBP': 'British Pound',
    'EUR': 'Euro',
    'KRW': 'South Korean Won',
    'AUD': 'Australian Dollar',
    'CAD': 'Canadian Dollar',
    'CHF': 'Swiss Franc',
    'HKD': 'Hong Kong Dollar',
    'TWD': 'New Taiwan Dollar',
    'INR': 'Indian Rupee',
    'IDR': 'Indonesian Rupiah',
    'PHP': 'Philippine Peso',
    'VND': 'Vietnamese Dong',
    'LAK': 'Lao Kip',
    'KHR': 'Cambodian Riel',
    'BDT': 'Bangladeshi Taka',
    'NZD': 'New Zealand Dollar',
    'AED': 'UAE Dirham',
    'SAR': 'Saudi Riyal',
  };

  /// Builds a [UnitDefinition] for any currency code returned by the sheet.
  static UnitDefinition currencyUnitForCode(String code) {
    final normalized = code.trim().toUpperCase();
    final standardList = standardUnits[UnitCategoryId.currency] ?? const [];
    for (final unit in standardList) {
      if (unit.id == normalized) return unit;
    }
    return UnitDefinition(
      id: normalized,
      name: knownCurrencyNames[normalized] ?? normalized,
      symbol: normalized,
      category: UnitCategoryId.currency,
      factorToBase: 1.0,
    );
  }

  static const List<String> currencyCodes = [
    'USD',
    'EUR',
    'GBP',
    'SGD',
    'THB',
    'CNY',
    'MYR',
    'JPY',
    'KRW',
    'INR',
    'MMK',
  ];

  /// Standard bundled units per category (base units listed cleanly).
  static const Map<UnitCategoryId, List<UnitDefinition>> standardUnits = {
    // A. Weight / Mass (Base: Gram g)
    // 1 PeikThar (Viss) = 100 KyatThar = 3.6 lb = 57.6 oz = 1.632932532 kg
    UnitCategoryId.weight: [
      UnitDefinition(id: 'mg', name: 'Milligram', symbol: 'mg', category: UnitCategoryId.weight, factorToBase: 0.001),
      UnitDefinition(id: 'g', name: 'Gram', symbol: 'g', category: UnitCategoryId.weight, factorToBase: 1.0),
      UnitDefinition(id: 'kg', name: 'Kilogram', symbol: 'kg', category: UnitCategoryId.weight, factorToBase: 1000.0),
      UnitDefinition(id: 't', name: 'Metric Ton', symbol: 't', category: UnitCategoryId.weight, factorToBase: 1000000.0),
      UnitDefinition(id: 'oz', name: 'Ounce', symbol: 'oz', category: UnitCategoryId.weight, factorToBase: 28.349523125),
      UnitDefinition(id: 'lb', name: 'Pound', symbol: 'lb', category: UnitCategoryId.weight, factorToBase: 453.59237),
      UnitDefinition(id: 'kt', name: 'KyatThar', symbol: 'kt', category: UnitCategoryId.weight, factorToBase: 16.32932532, note: '1/100 PeikThar (0.576 oz)'),
      UnitDefinition(id: 'pt', name: 'PeikThar (Viss)', symbol: 'pt', category: UnitCategoryId.weight, factorToBase: 1632.932532, note: '100 kt = 3.6 lb = 57.6 oz'),
    ],

    // Packaging / Quantity (Base: Piece pcs)
    UnitCategoryId.packaging: [
      UnitDefinition(id: 'pcs', name: 'Piece', symbol: 'pcs', category: UnitCategoryId.packaging, factorToBase: 1.0),
      UnitDefinition(id: 'pair', name: 'Pair', symbol: 'pair', category: UnitCategoryId.packaging, factorToBase: 2.0),
      UnitDefinition(id: 'dozen', name: 'Dozen', symbol: 'doz', category: UnitCategoryId.packaging, factorToBase: 12.0),
      UnitDefinition(id: 'score', name: 'Score', symbol: 'score', category: UnitCategoryId.packaging, factorToBase: 20.0),
      UnitDefinition(id: 'gross', name: 'Gross', symbol: 'gross', category: UnitCategoryId.packaging, factorToBase: 144.0),
      // Default shopkeeper packaging (overridable via custom_packaging in SQLite)
      UnitDefinition(id: 'pack', name: 'Pack (Default 6)', symbol: 'pack', category: UnitCategoryId.packaging, factorToBase: 6.0),
      UnitDefinition(id: 'box', name: 'Box (Default 12)', symbol: 'box', category: UnitCategoryId.packaging, factorToBase: 12.0),
      UnitDefinition(id: 'carton', name: 'Carton (Default 12 boxes)', symbol: 'ctn', category: UnitCategoryId.packaging, factorToBase: 144.0),
    ],

    // B. Length (Base: Meter m)
    UnitCategoryId.length: [
      UnitDefinition(id: 'mm', name: 'Millimeter', symbol: 'mm', category: UnitCategoryId.length, factorToBase: 0.001),
      UnitDefinition(id: 'cm', name: 'Centimeter', symbol: 'cm', category: UnitCategoryId.length, factorToBase: 0.01),
      UnitDefinition(id: 'm', name: 'Meter', symbol: 'm', category: UnitCategoryId.length, factorToBase: 1.0),
      UnitDefinition(id: 'km', name: 'Kilometer', symbol: 'km', category: UnitCategoryId.length, factorToBase: 1000.0),
      UnitDefinition(id: 'in', name: 'Inch', symbol: 'in', category: UnitCategoryId.length, factorToBase: 0.0254),
      UnitDefinition(id: 'ft', name: 'Foot', symbol: 'ft', category: UnitCategoryId.length, factorToBase: 0.3048),
      UnitDefinition(id: 'yd', name: 'Yard', symbol: 'yd', category: UnitCategoryId.length, factorToBase: 0.9144),
      UnitDefinition(id: 'mi', name: 'Mile', symbol: 'mi', category: UnitCategoryId.length, factorToBase: 1609.344),
    ],

    // C. Volume (Base: Liter L, US Customary units)
    UnitCategoryId.volume: [
      UnitDefinition(id: 'mL', name: 'Milliliter', symbol: 'mL', category: UnitCategoryId.volume, factorToBase: 0.001),
      UnitDefinition(id: 'L', name: 'Liter', symbol: 'L', category: UnitCategoryId.volume, factorToBase: 1.0),
      UnitDefinition(id: 'm3', name: 'Cubic Meter', symbol: 'm³', category: UnitCategoryId.volume, factorToBase: 1000.0),
      UnitDefinition(id: 'gal_us', name: 'US Gallon', symbol: 'gal', category: UnitCategoryId.volume, factorToBase: 3.785411784, note: 'US Liquid'),
      UnitDefinition(id: 'qt_us', name: 'US Quart', symbol: 'qt', category: UnitCategoryId.volume, factorToBase: 0.946352946, note: 'US Liquid'),
      UnitDefinition(id: 'pt_us', name: 'US Pint', symbol: 'pt', category: UnitCategoryId.volume, factorToBase: 0.473176473, note: 'US Liquid'),
      UnitDefinition(id: 'cup_us', name: 'US Cup', symbol: 'cup', category: UnitCategoryId.volume, factorToBase: 0.2365882365, note: 'US Legal/Customary'),
      UnitDefinition(id: 'fl_oz_us', name: 'US Fluid Ounce', symbol: 'fl oz', category: UnitCategoryId.volume, factorToBase: 0.0295735295625, note: 'US Customary'),
    ],

    // D. Area (Base: Square Meter m²)
    UnitCategoryId.area: [
      UnitDefinition(id: 'mm2', name: 'Square Millimeter', symbol: 'mm²', category: UnitCategoryId.area, factorToBase: 0.000001),
      UnitDefinition(id: 'cm2', name: 'Square Centimeter', symbol: 'cm²', category: UnitCategoryId.area, factorToBase: 0.0001),
      UnitDefinition(id: 'm2', name: 'Square Meter', symbol: 'm²', category: UnitCategoryId.area, factorToBase: 1.0),
      UnitDefinition(id: 'ha', name: 'Hectare', symbol: 'ha', category: UnitCategoryId.area, factorToBase: 10000.0),
      UnitDefinition(id: 'km2', name: 'Square Kilometer', symbol: 'km²', category: UnitCategoryId.area, factorToBase: 1000000.0),
      UnitDefinition(id: 'ft2', name: 'Square Foot', symbol: 'ft²', category: UnitCategoryId.area, factorToBase: 0.09290304),
      UnitDefinition(id: 'acre', name: 'Acre', symbol: 'ac', category: UnitCategoryId.area, factorToBase: 4046.8564224),
    ],

    // E. Temperature (Dedicated formulas)
    UnitCategoryId.temperature: [
      UnitDefinition(id: 'C', name: 'Celsius', symbol: '°C', category: UnitCategoryId.temperature, factorToBase: 1.0),
      UnitDefinition(id: 'F', name: 'Fahrenheit', symbol: '°F', category: UnitCategoryId.temperature, factorToBase: 1.0),
      UnitDefinition(id: 'K', name: 'Kelvin', symbol: 'K', category: UnitCategoryId.temperature, factorToBase: 1.0),
    ],

    // F. Time (Base: Second s)
    UnitCategoryId.time: [
      UnitDefinition(id: 'ms', name: 'Millisecond', symbol: 'ms', category: UnitCategoryId.time, factorToBase: 0.001),
      UnitDefinition(id: 's', name: 'Second', symbol: 's', category: UnitCategoryId.time, factorToBase: 1.0),
      UnitDefinition(id: 'min', name: 'Minute', symbol: 'min', category: UnitCategoryId.time, factorToBase: 60.0),
      UnitDefinition(id: 'hr', name: 'Hour', symbol: 'hr', category: UnitCategoryId.time, factorToBase: 3600.0),
      UnitDefinition(id: 'day', name: 'Day', symbol: 'day', category: UnitCategoryId.time, factorToBase: 86400.0),
      UnitDefinition(id: 'week', name: 'Week', symbol: 'wk', category: UnitCategoryId.time, factorToBase: 604800.0),
      UnitDefinition(id: 'month', name: 'Month (30 days)', symbol: 'mo', category: UnitCategoryId.time, factorToBase: 2592000.0),
      UnitDefinition(id: 'year', name: 'Year (365 days)', symbol: 'yr', category: UnitCategoryId.time, factorToBase: 31536000.0),
    ],

    // G. Speed (Base: Meter per Second m/s)
    UnitCategoryId.speed: [
      UnitDefinition(id: 'm_s', name: 'Meter per Second', symbol: 'm/s', category: UnitCategoryId.speed, factorToBase: 1.0),
      UnitDefinition(id: 'km_h', name: 'Kilometer per Hour', symbol: 'km/h', category: UnitCategoryId.speed, factorToBase: 1.0 / 3.6),
      UnitDefinition(id: 'mph', name: 'Mile per Hour', symbol: 'mph', category: UnitCategoryId.speed, factorToBase: 0.44704),
      UnitDefinition(id: 'kn', name: 'Knot', symbol: 'kn', category: UnitCategoryId.speed, factorToBase: 1852.0 / 3600.0),
    ],

    // H. Digital Storage (Base: Byte B; Decimal SI vs Binary IEC)
    UnitCategoryId.digitalStorage: [
      UnitDefinition(id: 'bit', name: 'Bit', symbol: 'b', category: UnitCategoryId.digitalStorage, factorToBase: 0.125),
      UnitDefinition(id: 'B', name: 'Byte', symbol: 'B', category: UnitCategoryId.digitalStorage, factorToBase: 1.0),
      UnitDefinition(id: 'KB', name: 'Kilobyte (Decimal)', symbol: 'KB', category: UnitCategoryId.digitalStorage, factorToBase: 1000.0, note: '10³ Bytes (SI)'),
      UnitDefinition(id: 'MB', name: 'Megabyte (Decimal)', symbol: 'MB', category: UnitCategoryId.digitalStorage, factorToBase: 1000000.0, note: '10⁶ Bytes (SI)'),
      UnitDefinition(id: 'GB', name: 'Gigabyte (Decimal)', symbol: 'GB', category: UnitCategoryId.digitalStorage, factorToBase: 1000000000.0, note: '10⁹ Bytes (SI)'),
      UnitDefinition(id: 'TB', name: 'Terabyte (Decimal)', symbol: 'TB', category: UnitCategoryId.digitalStorage, factorToBase: 1000000000000.0, note: '10¹² Bytes (SI)'),
      UnitDefinition(id: 'KiB', name: 'Kibibyte (Binary)', symbol: 'KiB', category: UnitCategoryId.digitalStorage, factorToBase: 1024.0, note: '2¹⁰ Bytes (IEC)'),
      UnitDefinition(id: 'MiB', name: 'Mebibyte (Binary)', symbol: 'MiB', category: UnitCategoryId.digitalStorage, factorToBase: 1048576.0, note: '2²⁰ Bytes (IEC)'),
      UnitDefinition(id: 'GiB', name: 'Gibibyte (Binary)', symbol: 'GiB', category: UnitCategoryId.digitalStorage, factorToBase: 1073741824.0, note: '2³⁰ Bytes (IEC)'),
    ],

    // I. Energy (Base: Joule J)
    UnitCategoryId.energy: [
      UnitDefinition(id: 'J', name: 'Joule', symbol: 'J', category: UnitCategoryId.energy, factorToBase: 1.0),
      UnitDefinition(id: 'kJ', name: 'Kilojoule', symbol: 'kJ', category: UnitCategoryId.energy, factorToBase: 1000.0),
      UnitDefinition(id: 'cal', name: 'Calorie', symbol: 'cal', category: UnitCategoryId.energy, factorToBase: 4.184),
      UnitDefinition(id: 'kcal', name: 'Kilocalorie', symbol: 'kcal', category: UnitCategoryId.energy, factorToBase: 4184.0),
      UnitDefinition(id: 'kWh', name: 'Kilowatt-hour', symbol: 'kWh', category: UnitCategoryId.energy, factorToBase: 3600000.0),
    ],

    // J. Power (Base: Watt W)
    UnitCategoryId.power: [
      UnitDefinition(id: 'W', name: 'Watt', symbol: 'W', category: UnitCategoryId.power, factorToBase: 1.0),
      UnitDefinition(id: 'kW', name: 'Kilowatt', symbol: 'kW', category: UnitCategoryId.power, factorToBase: 1000.0),
      UnitDefinition(id: 'hp', name: 'Horsepower (Mechanical)', symbol: 'hp', category: UnitCategoryId.power, factorToBase: 745.6998715822702),
    ],

    // K. Pressure (Base: Pascal Pa)
    UnitCategoryId.pressure: [
      UnitDefinition(id: 'Pa', name: 'Pascal', symbol: 'Pa', category: UnitCategoryId.pressure, factorToBase: 1.0),
      UnitDefinition(id: 'kPa', name: 'Kilopascal', symbol: 'kPa', category: UnitCategoryId.pressure, factorToBase: 1000.0),
      UnitDefinition(id: 'bar', name: 'Bar', symbol: 'bar', category: UnitCategoryId.pressure, factorToBase: 100000.0),
      UnitDefinition(id: 'psi', name: 'PSI', symbol: 'psi', category: UnitCategoryId.pressure, factorToBase: 6894.757293168361),
      UnitDefinition(id: 'atm', name: 'Atmosphere', symbol: 'atm', category: UnitCategoryId.pressure, factorToBase: 101325.0),
    ],

    // L. Cooking / Kitchen Measurements (Base: Milliliter mL, US Customary)
    UnitCategoryId.cooking: [
      UnitDefinition(id: 'tsp', name: 'Teaspoon (US)', symbol: 'tsp', category: UnitCategoryId.cooking, factorToBase: 4.92892159375),
      UnitDefinition(id: 'tbsp', name: 'Tablespoon (US)', symbol: 'tbsp', category: UnitCategoryId.cooking, factorToBase: 14.78676478125),
      UnitDefinition(id: 'mL', name: 'Milliliter', symbol: 'mL', category: UnitCategoryId.cooking, factorToBase: 1.0),
      UnitDefinition(id: 'L', name: 'Liter', symbol: 'L', category: UnitCategoryId.cooking, factorToBase: 1000.0),
      UnitDefinition(id: 'cup', name: 'Cup (US)', symbol: 'cup', category: UnitCategoryId.cooking, factorToBase: 236.5882365),
      UnitDefinition(id: 'fl_oz', name: 'Fluid Ounce (US)', symbol: 'fl oz', category: UnitCategoryId.cooking, factorToBase: 29.5735295625),
    ],

    // M. Fuel Economy (Dedicated inverse formulas)
    UnitCategoryId.fuelEconomy: [
      UnitDefinition(id: 'km_L', name: 'Kilometer per Liter', symbol: 'km/L', category: UnitCategoryId.fuelEconomy, factorToBase: 1.0),
      UnitDefinition(id: 'L_100km', name: 'Liter per 100 km', symbol: 'L/100km', category: UnitCategoryId.fuelEconomy, factorToBase: 1.0),
      UnitDefinition(id: 'mpg', name: 'Miles per Gallon (US)', symbol: 'MPG', category: UnitCategoryId.fuelEconomy, factorToBase: 1.0),
    ],

    // N. Currency (Factor resolved dynamically from cached/live Google Apps Script MMK rates)
    UnitCategoryId.currency: [
      UnitDefinition(id: 'THB', name: 'Thai Baht (Thailand)', symbol: 'THB', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'CNY', name: 'Chinese Yuan (China)', symbol: 'CNY', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'JPY', name: 'Japanese Yen (Japan)', symbol: 'JPY', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'USD', name: 'US Dollar', symbol: 'USD', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'SGD', name: 'Singapore Dollar', symbol: 'SGD', category: UnitCategoryId.currency, factorToBase: 1.0, note: 'S\$ / SUSD'),
      UnitDefinition(id: 'GBP', name: 'British Pound', symbol: 'GBP', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'MMK', name: 'Myanmar Kyat', symbol: 'MMK', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'EUR', name: 'Euro', symbol: 'EUR', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'MYR', name: 'Malaysian Ringgit', symbol: 'MYR', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'KRW', name: 'South Korean Won', symbol: 'KRW', category: UnitCategoryId.currency, factorToBase: 1.0),
      UnitDefinition(id: 'INR', name: 'Indian Rupee', symbol: 'INR', category: UnitCategoryId.currency, factorToBase: 1.0),
    ],
  };
}
