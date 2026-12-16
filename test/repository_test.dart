import 'package:flutter_test/flutter_test.dart';
import 'package:shop_calculator/core/utils/format_number.dart';
import 'package:shop_calculator/features/calculator/data/standard_calculator_repository.dart';
import 'package:shop_calculator/features/converter/data/converter_repository.dart';
import 'package:shop_calculator/features/converter/domain/unit_model.dart';
import 'package:shop_calculator/features/history/data/history_repository.dart';
import 'package:shop_calculator/features/history/domain/history_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  group('HistoryRepository CRUD & integrity', () {
    test('inserts, checks existsById, updates paid/change, queries daily total, and deletes',
        () async {
      final repo = HistoryRepository.instance;
      await repo.deleteAll();

      final date = DateTime(2026, 12, 10, 9, 30);
      final id = await repo.insert(
        HistoryModel(
          expression: '150+50',
          result: '200',
          createdAt: date,
        ),
      );
      expect(id, greaterThan(0));
      expect(await repo.existsById(id), isTrue);

      final updatedRows = await repo.update(
        HistoryModel(
          id: id,
          expression: '150+100',
          result: '250',
          createdAt: date,
          paidMinor: 30000,
          changeMinor: 5000,
        ),
      );
      expect(updatedRows, 1);

      final recent = await repo.getRecent(5);
      expect(recent.length, 1);
      expect(recent.first.expression, '150+100');
      expect(recent.first.result, '250');
      expect(recent.first.paidMinor, 30000);
      expect(recent.first.changeMinor, 5000);

      final dateKey = FormatNumber.dateKeyFromDateTime(date);
      expect(await repo.getDailyTotalMinor(dateKey), 25000);

      expect(await repo.delete(id), 1);
      expect(await repo.existsById(id), isFalse);
      expect(await repo.getAll(), isEmpty);
    });
  });

  group('StandardCalculatorRepository CRUD', () {
    test('inserts, reads recent/all, deletes single item, and clears all', () async {
      final repo = StandardCalculatorRepository.instance;
      await repo.deleteAll();

      final t1 = DateTime(2026, 12, 11, 10, 0);
      final t2 = DateTime(2026, 12, 11, 10, 5);
      final id1 = await repo.insert(
        HistoryModel(expression: '10+20', result: '30', createdAt: t1),
      );
      final id2 = await repo.insert(
        HistoryModel(expression: '50×2', result: '100', createdAt: t2),
      );

      final recent = await repo.getRecent(1);
      expect(recent.length, 1);
      expect(recent.first.id, id2);
      expect(recent.first.result, '100');

      expect((await repo.getAll()).length, 2);
      expect(await repo.deleteOne(id1), 1);
      expect((await repo.getAll()).length, 1);

      await repo.deleteAll();
      expect(await repo.getAll(), isEmpty);
    });
  });

  group('ConverterRepository custom units, packaging & favorites CRUD', () {
    test('persists, updates, and deletes custom units, packaging rules, and favorites', () async {
      final repo = ConverterRepository.instance;
      final now = DateTime(2026, 12, 12, 8, 0);

      final unitId = await repo.insertCustomUnit(
        CustomUnit(
          name: 'Sack',
          symbol: 'sck',
          category: UnitCategoryId.weight.name,
          baseUnit: 'kg',
          conversionFactor: 50.0,
          createdAt: now,
        ),
      );
      expect(unitId, greaterThan(0));
      final units = await repo.getCustomUnits();
      expect(units.any((u) => u.id == unitId && u.symbol == 'sck'), isTrue);
      expect(await repo.deleteCustomUnit(unitId), 1);

      final pkgId = await repo.insertCustomPackaging(
        CustomPackaging(
          name: 'Crate',
          parentUnit: 'Crate',
          childUnit: 'pack',
          quantity: 12,
          createdAt: now,
        ),
      );
      expect(pkgId, greaterThan(0));

      await repo.updateCustomPackaging(
        CustomPackaging(
          id: pkgId,
          name: 'Large Crate',
          parentUnit: 'Large Crate',
          childUnit: 'pack',
          quantity: 24,
          createdAt: now,
        ),
      );
      final pkgs = await repo.getCustomPackaging();
      expect(pkgs.any((p) => p.id == pkgId && p.quantity == 24), isTrue);
      expect(await repo.deleteCustomPackaging(pkgId), 1);

      await repo.addFavoriteConversion(
        FavoriteConversion(
          category: UnitCategoryId.length.name,
          fromUnit: 'ft',
          toUnit: 'm',
          createdAt: now,
        ),
      );
      expect(
        (await repo.getFavoriteConversions())
            .any((f) => f.category == UnitCategoryId.length.name && f.fromUnit == 'ft'),
        isTrue,
      );
      await repo.removeFavoriteConversion(
        category: UnitCategoryId.length.name,
        fromUnit: 'ft',
        toUnit: 'm',
      );
      expect(
        (await repo.getFavoriteConversions())
            .any((f) => f.category == UnitCategoryId.length.name && f.fromUnit == 'ft'),
        isFalse,
      );
    });
  });
}
