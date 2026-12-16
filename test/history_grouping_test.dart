import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shop_calculator/features/history/domain/history_model.dart';

void main() {
  test('Sales group accurately by calendar date with correct totals', () {
    final today = DateTime(2026, 12, 5, 14, 0);
    final yesterday = today.subtract(const Duration(days: 1));

    final history = [
      HistoryModel(
        id: 1,
        expression: '100 + 200',
        result: '300',
        createdAt: today,
      ),
      HistoryModel(
        id: 2,
        expression: '50 × 4',
        result: '200',
        createdAt: today.subtract(const Duration(hours: 2)),
      ),
      HistoryModel(
        id: 3,
        expression: '1,000 - 150',
        result: '850',
        createdAt: yesterday,
      ),
    ];

    // Grouping logic
    final Map<String, List<HistoryModel>> map = {};
    for (final item in history) {
      final key = DateFormat('yyyy-MM-dd').format(item.createdAt);
      map.putIfAbsent(key, () => []).add(item);
    }

    expect(map.keys.length, 2);

    final todayKey = DateFormat('yyyy-MM-dd').format(today);
    final todaySales = map[todayKey]!;
    expect(todaySales.length, 2);

    double todayTotal = 0;
    for (final s in todaySales) {
      todayTotal += double.parse(s.result.replaceAll(',', ''));
    }
    expect(todayTotal, 500.0);
  });
}
