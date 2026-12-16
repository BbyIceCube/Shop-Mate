import '../../../core/utils/format_number.dart';

/// Data model representing a saved bill calculation with exact integer minor units.
class HistoryModel {
  final int? id;
  final int dateKey;
  final String expression;
  final int resultMinor;
  final int? paidMinor;
  final int? changeMinor;
  final DateTime createdAt;

  HistoryModel({
    this.id,
    int? dateKey,
    required this.expression,
    int? resultMinor,
    String? result,
    this.paidMinor,
    this.changeMinor,
    required this.createdAt,
  })  : assert(resultMinor != null || result != null, 'Provide either resultMinor or result'),
        dateKey = dateKey ?? FormatNumber.dateKeyFromDateTime(createdAt),
        resultMinor = resultMinor ?? FormatNumber.toMinorUnits(result ?? '0');

  /// Formatted display string derived from exact integer minor units.
  String get result => FormatNumber.fromMinorUnits(resultMinor);

  /// Factory constructor to deserialize from an SQLite row map (supports v1–v4).
  factory HistoryModel.fromMap(Map<String, dynamic> map) {
    final DateTime parsedCreatedAt;
    if (map.containsKey('created_at')) {
      final secs = map['created_at'] as int? ?? 0;
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true).toLocal();
    } else {
      final ms = map['createdAt'] as int? ?? DateTime.now().millisecondsSinceEpoch;
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
    }

    final int parsedMinor;
    if (map.containsKey('result_minor')) {
      parsedMinor = map['result_minor'] as int? ?? 0;
    } else {
      parsedMinor = FormatNumber.toMinorUnits(map['result'] as String? ?? '0');
    }

    final int parsedDateKey =
        map['date_key'] as int? ?? FormatNumber.dateKeyFromDateTime(parsedCreatedAt);

    return HistoryModel(
      id: map['id'] as int?,
      dateKey: parsedDateKey,
      expression: map['expression'] as String? ?? '',
      resultMinor: parsedMinor,
      paidMinor: map['paid_minor'] as int?,
      changeMinor: map['change_minor'] as int?,
      createdAt: parsedCreatedAt,
    );
  }

  /// Serializes instance into an optimized v4 SQLite-compatible map.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date_key': dateKey,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch ~/ 1000,
      'expression': expression,
      'result_minor': resultMinor,
      'paid_minor': paidMinor,
      'change_minor': changeMinor,
    };
  }

  HistoryModel copyWith({
    int? id,
    int? dateKey,
    String? expression,
    int? resultMinor,
    String? result,
    int? paidMinor,
    int? changeMinor,
    bool clearPaymentDetails = false,
    DateTime? createdAt,
  }) {
    final nextCreatedAt = createdAt ?? this.createdAt;
    return HistoryModel(
      id: id ?? this.id,
      dateKey: dateKey ?? (createdAt != null ? FormatNumber.dateKeyFromDateTime(nextCreatedAt) : this.dateKey),
      expression: expression ?? this.expression,
      resultMinor: resultMinor ?? (result != null ? FormatNumber.toMinorUnits(result) : this.resultMinor),
      paidMinor: clearPaymentDetails ? null : (paidMinor ?? this.paidMinor),
      changeMinor: clearPaymentDetails ? null : (changeMinor ?? this.changeMinor),
      createdAt: nextCreatedAt,
    );
  }

  @override
  String toString() =>
      'HistoryModel(id: $id, dateKey: $dateKey, expression: $expression, result: $result, paidMinor: $paidMinor, changeMinor: $changeMinor, createdAt: $createdAt)';
}

/// Aggregated daily sales summary computed via SQL SUM() and COUNT().
class DailySummary {
  final int dateKey;
  final DateTime date;
  final int saleCount;
  final int totalMinor;

  const DailySummary({
    required this.dateKey,
    required this.date,
    required this.saleCount,
    required this.totalMinor,
  });

  String get formattedTotal => FormatNumber.fromMinorUnits(totalMinor);
}
