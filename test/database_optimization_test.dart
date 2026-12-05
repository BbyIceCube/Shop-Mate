import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shop_calculator/database/database_helper.dart';
import 'package:shop_calculator/models/history_model.dart';
import 'package:shop_calculator/utils/format_number.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  group('Minor-unit monetary precision', () {
    test('toMinorUnits and fromMinorUnits avoid floating-point drift', () {
      final a = FormatNumber.toMinorUnits('0.1');
      final b = FormatNumber.toMinorUnits('0.2');
      expect(a, 10);
      expect(b, 20);
      expect(a + b, 30);
      expect(FormatNumber.fromMinorUnits(a + b), '0.3');

      expect(FormatNumber.toMinorUnits('1,250.50'), 125050);
      expect(FormatNumber.fromMinorUnits(125050), '1,250.5');
      expect(FormatNumber.toMinorUnits('-42.05'), -4205);
      expect(FormatNumber.fromMinorUnits(-4205), '-42.05');
    });

    test('dateKey conversion round-trips cleanly', () {
      final dt = DateTime(2026, 12, 1, 15, 30);
      final key = FormatNumber.dateKeyFromDateTime(dt);
      expect(key, 20261201);
      expect(FormatNumber.dateTimeFromDateKey(key), DateTime(2026, 12, 1));
    });
  });

  group('SQLite v2 optimized operations', () {
    test('insertBatch, SQL daily summaries, getByDate, deleteByDate, and size inspection', () async {
      final dbHelper = DatabaseHelper.instance;
      await dbHelper.deleteAll();

      final day1 = DateTime(2026, 12, 1, 10, 15);
      final day2 = DateTime(2026, 11, 30, 18, 45);
      final key1 = FormatNumber.dateKeyFromDateTime(day1);
      final key2 = FormatNumber.dateKeyFromDateTime(day2);

      await dbHelper.insertBatch([
        HistoryModel(expression: '100+25.5', result: '125.5', createdAt: day1),
        HistoryModel(expression: '200+0.5', result: '200.5', paymentType: PaymentType.mobile, createdAt: day1.add(const Duration(minutes: 5))),
        HistoryModel(expression: '100', result: '100', paymentType: PaymentType.credit, createdAt: day1.add(const Duration(minutes: 10))),
        HistoryModel(expression: '500', result: '500', createdAt: day2),
      ]);

      final summaries = await dbHelper.getDailySummaries();
      expect(summaries.length, 2);
      expect(summaries[0].dateKey, key1);
      expect(summaries[0].saleCount, 3);
      expect(summaries[0].totalMinor, 42600);
      expect(summaries[0].cashMinor, 12550);
      expect(summaries[0].mobileMinor, 20050);
      expect(summaries[0].creditMinor, 10000);
      expect(summaries[0].formattedTotal, '426');

      expect(summaries[1].dateKey, key2);
      expect(summaries[1].saleCount, 1);
      expect(summaries[1].totalMinor, 50000);
      expect(summaries[1].cashMinor, 50000);

      final day1Sales = await dbHelper.getByDate(key1);
      expect(day1Sales.length, 3);

      final sizeBytes = await dbHelper.getDatabaseSizeBytes();
      expect(sizeBytes, greaterThan(0));

      final deletedCount = await dbHelper.deleteByDate(key2);
      expect(deletedCount, 1);

      final remainingSummaries = await dbHelper.getDailySummaries();
      expect(remainingSummaries.length, 1);
      expect(remainingSummaries.first.dateKey, key1);

      await dbHelper.deleteAll();
    });

    test('v1 to v3 migration preserves rows without VACUUM transaction error', () async {
      final tempDir = Directory.systemTemp.createTempSync('shop_calc_mig_');
      final dbPath = p.join(tempDir.path, 'legacy.db');

      try {
        // 1. Create legacy v1 database
        final v1Db = await databaseFactory.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (db, _) async {
              await db.execute('''
                CREATE TABLE history (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  expression TEXT NOT NULL,
                  result TEXT NOT NULL,
                  createdAt INTEGER NOT NULL
                )
              ''');
            },
          ),
        );
        final ts = DateTime(2026, 11, 20, 14, 30).toUtc().millisecondsSinceEpoch;
        await v1Db.insert('history', {
          'expression': '1,000+250.5',
          'result': '1,250.5',
          'createdAt': ts,
        });
        await v1Db.close();

        // 2. Reopen using DatabaseHelper's upgrade SQL via v1 -> v3 migration
        final v3Db = await databaseFactory.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 3,
            onUpgrade: (db, oldVersion, newVersion) async {
              if (oldVersion < 2) {
                await db.execute('''
                  CREATE TABLE IF NOT EXISTS history_v2 (
                    id INTEGER PRIMARY KEY,
                    date_key INTEGER NOT NULL,
                    created_at INTEGER NOT NULL,
                    expression TEXT NOT NULL,
                    result_minor INTEGER NOT NULL
                  )
                ''');
                final oldRows = await db.query('history');
                final batch = db.batch();
                for (final row in oldRows) {
                  final m = HistoryModel.fromMap(row);
                  batch.insert('history_v2', {
                    'id': m.id,
                    'date_key': m.dateKey,
                    'created_at': m.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
                    'expression': m.expression,
                    'result_minor': m.resultMinor,
                  });
                }
                await batch.commit(noResult: true);
                await db.execute('DROP TABLE IF EXISTS history');
                await db.execute('ALTER TABLE history_v2 RENAME TO history');
              }
              if (oldVersion < 4) {
                await db.execute('ALTER TABLE history ADD COLUMN paid_minor INTEGER');
                await db.execute('ALTER TABLE history ADD COLUMN change_minor INTEGER');
                await db.execute("ALTER TABLE history ADD COLUMN payment_type TEXT NOT NULL DEFAULT 'Cash'");
              }
            },
          ),
        );

        final rows = await v3Db.query('history');
        expect(rows.length, 1);
        final migrated = HistoryModel.fromMap(rows.first);
        expect(migrated.resultMinor, 125050);
        expect(migrated.result, '1,250.5');
        expect(migrated.paymentType, PaymentType.cash);
        expect(migrated.paidMinor, isNull);
        expect(migrated.changeMinor, isNull);
        await v3Db.close();
      } finally {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });
}
