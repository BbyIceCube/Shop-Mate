import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_calculator/features/calculator/data/standard_calculator_repository.dart';
import 'package:shop_calculator/features/converter/data/converter_repository.dart';
import 'package:shop_calculator/features/converter/data/currency_service.dart';
import 'package:shop_calculator/features/converter/domain/unit_converter_engine.dart';
import 'package:shop_calculator/features/converter/domain/unit_definitions.dart';
import 'package:shop_calculator/features/converter/domain/unit_model.dart';
import 'package:shop_calculator/features/history/data/history_repository.dart';
import 'package:shop_calculator/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

UnitDefinition _unit(UnitCategoryId cat, String id) {
  return UnitDefinitions.standardUnits[cat]!.firstWhere((u) => u.id == id);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  group('UnitConverterEngine - Standard & Special Categories', () {
    test('Weight converts kg, lb, PeikThar (pt), and KyatThar (kt) accurately', () {
      final kg = _unit(UnitCategoryId.weight, 'kg');
      final g = _unit(UnitCategoryId.weight, 'g');
      final lb = _unit(UnitCategoryId.weight, 'lb');
      final pt = _unit(UnitCategoryId.weight, 'pt');
      final kt = _unit(UnitCategoryId.weight, 'kt');
      final oz = _unit(UnitCategoryId.weight, 'oz');

      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.weight, fromUnit: kg, toUnit: g), 1000.0);
      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.weight, fromUnit: pt, toUnit: kt), closeTo(100.0, 1e-9));
      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.weight, fromUnit: pt, toUnit: lb), closeTo(3.6, 1e-6));
      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.weight, fromUnit: pt, toUnit: oz), closeTo(57.6, 1e-6));
      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.weight, fromUnit: pt, toUnit: kg), closeTo(1.632932532, 1e-6));
    });

    test('Length, Volume (US), Area, Time, Speed, Energy, Power, Pressure, Cooking', () {
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.length,
          fromUnit: _unit(UnitCategoryId.length, 'ft'),
          toUnit: _unit(UnitCategoryId.length, 'in'),
        ),
        closeTo(12.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.volume,
          fromUnit: _unit(UnitCategoryId.volume, 'gal_us'),
          toUnit: _unit(UnitCategoryId.volume, 'fl_oz_us'),
        ),
        closeTo(128.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.area,
          fromUnit: _unit(UnitCategoryId.area, 'km2'),
          toUnit: _unit(UnitCategoryId.area, 'ha'),
        ),
        closeTo(100.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 2,
          category: UnitCategoryId.time,
          fromUnit: _unit(UnitCategoryId.time, 'hr'),
          toUnit: _unit(UnitCategoryId.time, 'min'),
        ),
        120.0,
      );
      expect(
        UnitConverterEngine.convert(
          value: 36,
          category: UnitCategoryId.speed,
          fromUnit: _unit(UnitCategoryId.speed, 'km_h'),
          toUnit: _unit(UnitCategoryId.speed, 'm_s'),
        ),
        closeTo(10.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.energy,
          fromUnit: _unit(UnitCategoryId.energy, 'kWh'),
          toUnit: _unit(UnitCategoryId.energy, 'kJ'),
        ),
        closeTo(3600.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.power,
          fromUnit: _unit(UnitCategoryId.power, 'kW'),
          toUnit: _unit(UnitCategoryId.power, 'W'),
        ),
        1000.0,
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.pressure,
          fromUnit: _unit(UnitCategoryId.pressure, 'atm'),
          toUnit: _unit(UnitCategoryId.pressure, 'kPa'),
        ),
        closeTo(101.325, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.cooking,
          fromUnit: _unit(UnitCategoryId.cooking, 'tbsp'),
          toUnit: _unit(UnitCategoryId.cooking, 'tsp'),
        ),
        closeTo(3.0, 1e-9),
      );
    });

    test('Digital Storage distinguishes Decimal (KB) from Binary (KiB)', () {
      final b = _unit(UnitCategoryId.digitalStorage, 'B');
      final kb = _unit(UnitCategoryId.digitalStorage, 'KB');
      final kib = _unit(UnitCategoryId.digitalStorage, 'KiB');

      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.digitalStorage, fromUnit: kb, toUnit: b), 1000.0);
      expect(UnitConverterEngine.convert(value: 1, category: UnitCategoryId.digitalStorage, fromUnit: kib, toUnit: b), 1024.0);
    });

    test('Temperature handles dedicated formulas including negatives', () {
      final c = _unit(UnitCategoryId.temperature, 'C');
      final f = _unit(UnitCategoryId.temperature, 'F');
      final k = _unit(UnitCategoryId.temperature, 'K');

      expect(UnitConverterEngine.convert(value: 0, category: UnitCategoryId.temperature, fromUnit: c, toUnit: f), closeTo(32.0, 1e-9));
      expect(UnitConverterEngine.convert(value: 100, category: UnitCategoryId.temperature, fromUnit: c, toUnit: k), closeTo(373.15, 1e-9));
      expect(UnitConverterEngine.convert(value: -40, category: UnitCategoryId.temperature, fromUnit: c, toUnit: f), closeTo(-40.0, 1e-9));
    });

    test('Fuel economy handles inverse relationships and guards zero', () {
      final kmL = _unit(UnitCategoryId.fuelEconomy, 'km_L');
      final l100 = _unit(UnitCategoryId.fuelEconomy, 'L_100km');

      expect(UnitConverterEngine.convert(value: 10, category: UnitCategoryId.fuelEconomy, fromUnit: kmL, toUnit: l100), closeTo(10.0, 1e-9));
      expect(UnitConverterEngine.convert(value: 20, category: UnitCategoryId.fuelEconomy, fromUnit: kmL, toUnit: l100), closeTo(5.0, 1e-9));
      expect(UnitConverterEngine.convert(value: 0, category: UnitCategoryId.fuelEconomy, fromUnit: kmL, toUnit: l100), isNull);
    });

    test('Currency converts using live/cached USD rate map', () {
      final usd = _unit(UnitCategoryId.currency, 'USD');
      final mmk = _unit(UnitCategoryId.currency, 'MMK');
      final thb = _unit(UnitCategoryId.currency, 'THB');
      final rates = {'USD': 1.0, 'MMK': 2100.0, 'THB': 35.0};

      expect(
        UnitConverterEngine.convert(
          value: 10,
          category: UnitCategoryId.currency,
          fromUnit: usd,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(21000.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 350,
          category: UnitCategoryId.currency,
          fromUnit: thb,
          toUnit: usd,
          currencyRatesFromUsd: rates,
        ),
        closeTo(10.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 10,
          category: UnitCategoryId.currency,
          fromUnit: usd,
          toUnit: mmk,
          currencyRatesFromUsd: null,
        ),
        isNull,
      );
    });

    test('CurrencyService parses Apps Script MMK-priced JSON into USD rates', () {
      const samplePayload =
          '[{"currency":"MMK","price":1,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"USD","price":5200,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"THB","price":157,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"SGD","price":4100,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"CNY","price":795,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"JPY","price":33,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"MYR","price":1288,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"GBP","price":6962,"updated":"2026-12-11T17:30:00.000Z"},'
          '{"currency":"EUR","price":5845,"updated":"2026-12-11T17:30:00.000Z"}]';

      final parsed = CurrencyService.parseRatesResponse(samplePayload);
      expect(parsed, isNotNull);
      final rates = parsed!.rates;
      expect(
        parsed.sourceUpdatedAt,
        DateTime.parse('2026-12-11T17:30:00.000Z').toLocal(),
      );
      expect(rates['USD'], 1.0);
      expect(rates['MMK'], closeTo(5200.0, 1e-9));
      expect(rates['THB'], closeTo(5200.0 / 157.0, 1e-9));

      final usd = _unit(UnitCategoryId.currency, 'USD');
      final mmk = _unit(UnitCategoryId.currency, 'MMK');
      final thb = _unit(UnitCategoryId.currency, 'THB');

      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.currency,
          fromUnit: usd,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(5200.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 10,
          category: UnitCategoryId.currency,
          fromUnit: thb,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(1570.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 52000,
          category: UnitCategoryId.currency,
          fromUnit: mmk,
          toUnit: usd,
          currencyRatesFromUsd: rates,
        ),
        closeTo(10.0, 1e-9),
      );

      expect(CurrencyService.parseRatesPayload('[]'), isNull);
      expect(CurrencyService.parseRatesPayload('{"error":"bad"}'), isNull);
    });

    test('CurrencyService parses new stringified "1 CODE" / "N MMK" / dd-MM-yy sheet payload', () {
      const sheetPayload =
          '[{"currency":"1 USD","price":"5380 MMK","updated":"15-12-26"},'
          '{"currency":"1 EUR","price":"5785 MMK","updated":"15-12-26"},'
          '{"currency":"1 GBP","price":"6920 MMK","updated":"15-12-26"},'
          '{"currency":"1 SGD","price":"4110 MMK","updated":"15-12-26"},'
          '{"currency":"1 THB","price":"158.73 MMK","updated":"15-12-26"},'
          '{"currency":"1 CNY","price":"804 MMK","updated":"15-12-26"},'
          '{"currency":"1 MYR","price":"1289 MMK","updated":"15-12-26"},'
          '{"currency":"1 JPY","price":"33.32 MMK","updated":"15-12-26"},'
          '{"currency":"1 KRW","price":"4.03 MMK","updated":"15-12-26"},'
          '{"currency":"1 INR","price":"58.49 MMK","updated":"15-12-26"}]';

      final parsed = CurrencyService.parseRatesResponse(sheetPayload);
      expect(parsed, isNotNull);
      expect(parsed!.sourceUpdatedAt, DateTime(2026, 12, 15));

      final rates = parsed.rates;
      expect(
        rates.keys.toList(),
        ['USD', 'EUR', 'GBP', 'SGD', 'THB', 'CNY', 'MYR', 'JPY', 'KRW', 'INR', 'MMK'],
      );

      final dynamicUnits = UnitConverterEngine.getUnitsForCategory(
        UnitCategoryId.currency,
        currencyRatesFromUsd: rates,
      );
      expect(dynamicUnits.length, 11);
      final krw = dynamicUnits.firstWhere((u) => u.id == 'KRW');
      final inr = dynamicUnits.firstWhere((u) => u.id == 'INR');
      final thb = dynamicUnits.firstWhere((u) => u.id == 'THB');
      final mmk = dynamicUnits.firstWhere((u) => u.id == 'MMK');
      expect(krw.name, 'South Korean Won');
      expect(inr.name, 'Indian Rupee');

      expect(
        UnitConverterEngine.convert(
          value: 1000,
          category: UnitCategoryId.currency,
          fromUnit: krw,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(4030.0, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 10,
          category: UnitCategoryId.currency,
          fromUnit: inr,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(584.9, 1e-9),
      );
      expect(
        UnitConverterEngine.convert(
          value: 100,
          category: UnitCategoryId.currency,
          fromUnit: thb,
          toUnit: mmk,
          currencyRatesFromUsd: rates,
        ),
        closeTo(15873.0, 1e-9),
      );
    });
  });

  group('Shopkeeper Packaging & Custom Units', () {
    test('Resolves multi-level packaging chains and rejects cycles', () {
      final customPkg = [
        CustomPackaging(id: 1, name: 'Noodle Box', parentUnit: 'box', childUnit: 'pcs', quantity: 24, createdAt: DateTime.now()),
        CustomPackaging(id: 2, name: 'Master Carton', parentUnit: 'carton', childUnit: 'box', quantity: 12, createdAt: DateTime.now()),
      ];

      final units = UnitConverterEngine.getUnitsForCategory(
        UnitCategoryId.packaging,
        customPackaging: customPkg,
      );
      final carton = units.firstWhere((u) => u.id == 'carton');
      final pcs = units.firstWhere((u) => u.id == 'pcs');

      expect(
        UnitConverterEngine.convert(
          value: 1,
          category: UnitCategoryId.packaging,
          fromUnit: carton,
          toUnit: pcs,
        ),
        288.0,
      );

      final cycleErr = UnitConverterEngine.validatePackagingRule(
        parentUnit: 'box',
        childUnit: 'carton',
        quantity: 2,
        existing: customPkg,
        editingId: 1,
      );
      expect(cycleErr, isNotNull);
    });
  });

  group('SQLite v3 Unit Converter Persistence', () {
    test('Persists history, favorites, custom rules, and cached currency rates', () async {
      final db = ConverterRepository.instance;
      await db.clearConversionHistory();

      final histId = await db.insertConversionHistory(
        ConversionHistoryItem(
          category: UnitCategoryId.weight.name,
          inputValue: 2,
          fromUnit: 'kg',
          toUnit: 'g',
          result: '2,000',
          createdAt: DateTime.now(),
        ),
      );
      expect(histId, greaterThan(0));
      final history = await db.getConversionHistory();
      expect(history.length, 1);
      expect(history.first.result, '2,000');

      await db.addFavoriteConversion(
        FavoriteConversion(
          category: UnitCategoryId.weight.name,
          fromUnit: 'kg',
          toUnit: 'g',
          createdAt: DateTime.now(),
        ),
      );
      final favs = await db.getFavoriteConversions();
      expect(favs.any((f) => f.fromUnit == 'kg' && f.toUnit == 'g'), isTrue);

      await db.saveExchangeRates(
        baseCurrency: 'USD',
        rates: {'USD': 1.0, 'MMK': 2100.0},
        updatedAt: DateTime(2026, 12, 1, 12, 0),
        sourceUpdatedAt: DateTime(2026, 12, 12),
      );
      final cached = await db.getCachedExchangeRates('USD');
      expect(cached, isNotNull);
      expect(cached!.isFromCache, isTrue);
      expect(cached.rates['MMK'], 2100.0);
      expect(cached.sourceUpdatedAt, DateTime(2026, 12, 12));

      await db.clearConversionHistory();
    });
  });

  testWidgets('Drawer includes Unit converter and navigates cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pump();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('ShopMate Calculator'), findsOneWidget);
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('Unit converter'), findsOneWidget);

    expect(
      tester.getTopLeft(find.text('ShopMate Calculator')).dy,
      lessThan(tester.getTopLeft(find.text('Calculator')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Calculator')).dy,
      lessThan(tester.getTopLeft(find.text('Unit converter')).dy),
    );

    await StandardCalculatorRepository.instance.deleteAll();
    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('Paid'), findsNothing);
    expect(find.text('No saved results yet'), findsOneWidget);
    expect(find.text('M+'), findsOneWidget);
    expect(find.text('00'), findsOneWidget);
    expect(find.text('±'), findsNothing);

    // Perform calculation in standard Calculator mode: verifies M+, Saved Results, History,
    // and that shopkeeper Sale History DB table remains untouched
    final countBefore = (await HistoryRepository.instance.getAll()).length;
    await tester.tap(find.text('1'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('8'));
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
    expect(find.text('= 20'), findsOneWidget);
    expect(find.text('Paid'), findsNothing);
    expect(find.text('Bill Saved ✓'), findsNothing);
    expect((await HistoryRepository.instance.getAll()).length, countBefore);
    expect((await StandardCalculatorRepository.instance.getAll()).length, 1);

    // Clearing ShopMate DB must not touch StandardCalculator DB
    await HistoryRepository.instance.deleteAll();
    expect((await StandardCalculatorRepository.instance.getAll()).length, 1);

    // M+ adds result to memory and M: pill updates
    await tester.tap(find.text('M+'));
    await tester.pumpAndSettle();
    expect(find.text('M: 20'), findsOneWidget);

    // History page opens cleanly without shopping terms and restores calculation
    await tester.tap(find.byKey(const Key('standard_history_button')));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsOneWidget);
    expect(find.text('12+8 = 20'), findsOneWidget);
    expect(find.textContaining('Total:'), findsNothing);
    expect(find.textContaining('sale'), findsNothing);
    await tester.tap(find.text('12+8 = 20'));
    await tester.pumpAndSettle();
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unit converter'));
    await tester.pumpAndSettle();

    expect(find.text('Unit Converter'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);
    expect(find.text('Currency'), findsOneWidget);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);

    final mainScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Other'), 200, scrollable: mainScroll);
    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Area'), findsNothing);

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Area'), 200, scrollable: mainScroll);
    expect(find.text('Area'), findsOneWidget);
  });

  testWidgets('Currency page is available and converts using saved rates',
      (WidgetTester tester) async {
    final parsed = CurrencyService.parseRatesResponse(
      '[{"currency":"1 USD","price":"5380 MMK","updated":"15-12-26"},'
      '{"currency":"1 KRW","price":"4.03 MMK","updated":"15-12-26"},'
      '{"currency":"1 INR","price":"58.49 MMK","updated":"15-12-26"}]',
    )!;
    await ConverterRepository.instance.saveExchangeRates(
      baseCurrency: 'USD',
      rates: parsed.rates,
      updatedAt: DateTime.now(),
      sourceUpdatedAt: parsed.sourceUpdatedAt,
    );

    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unit converter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('This page is unavailable.'), findsNothing);
    expect(find.byTooltip('Refresh exchange rates'), findsOneWidget);
    expect(find.text('Offline rates'), findsOneWidget);
    expect(find.textContaining('Last updated:'), findsOneWidget);
    expect(find.textContaining('15 Dec 2026'), findsOneWidget);
    expect(find.text('5,380'), findsWidgets);
    expect(find.text('South Korean Won'), findsOneWidget);
    expect(find.text('Indian Rupee'), findsOneWidget);
  });

  testWidgets('Currency page blurs with Turn on internet first when opened first time offline',
      (WidgetTester tester) async {
    await ConverterRepository.instance.clearExchangeRates();

    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unit converter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Turn on internet first'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
