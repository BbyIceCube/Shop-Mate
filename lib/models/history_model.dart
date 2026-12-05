import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/format_number.dart';

/// Canonical payment type values stored in SQLite (`cash`, `mobile`, `credit`)
/// along with display labels, icons, and colors.
class PaymentType {
  PaymentType._();

  static const String cash = 'cash';
  static const String mobile = 'mobile';
  static const String credit = 'credit';

  static const List<String> all = [cash, mobile, credit];

  /// Normalizes any stored or user-facing string (including legacy `'Cash'`)
  /// into `'cash'`, `'mobile'`, or `'credit'`.
  static String normalize(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    if (lower == 'mobile' || lower == 'mobile pay' || lower == 'mobile_pay') {
      return mobile;
    }
    if (lower == 'credit') {
      return credit;
    }
    return cash;
  }

  static String label(String type) {
    switch (normalize(type)) {
      case mobile:
        return 'Mobile Pay';
      case credit:
        return 'Credit';
      case cash:
      default:
        return 'Cash';
    }
  }

  static IconData icon(String type) {
    switch (normalize(type)) {
      case mobile:
        return Icons.qr_code_2_rounded;
      case credit:
        return Icons.credit_score_rounded;
      case cash:
      default:
        return Icons.payments_rounded;
    }
  }

  static Color color(String type) {
    switch (normalize(type)) {
      case mobile:
        return const Color(0xFF38BDF8);
      case credit:
        return AppColors.brand;
      case cash:
      default:
        return AppColors.saveKey;
    }
  }
}

/// Data model representing a saved bill calculation with exact integer minor units.
class HistoryModel {
  final int? id;
  final int dateKey;
  final String expression;
  final int resultMinor;
  final int? paidMinor;
  final int? changeMinor;
  final String paymentType;
  final DateTime createdAt;

  HistoryModel({
    this.id,
    int? dateKey,
    required this.expression,
    int? resultMinor,
    String? result,
    this.paidMinor,
    this.changeMinor,
    String paymentType = PaymentType.cash,
    required this.createdAt,
  })  : assert(resultMinor != null || result != null, 'Provide either resultMinor or result'),
        dateKey = dateKey ?? FormatNumber.dateKeyFromDateTime(createdAt),
        resultMinor = resultMinor ?? FormatNumber.toMinorUnits(result ?? '0'),
        paymentType = PaymentType.normalize(paymentType);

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
      paymentType: PaymentType.normalize(map['payment_type'] as String?),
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
      'payment_type': paymentType,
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
    String? paymentType,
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
      paymentType: paymentType ?? this.paymentType,
      createdAt: nextCreatedAt,
    );
  }

  @override
  String toString() =>
      'HistoryModel(id: $id, dateKey: $dateKey, expression: $expression, result: $result, paidMinor: $paidMinor, changeMinor: $changeMinor, paymentType: $paymentType, createdAt: $createdAt)';
}

/// Aggregated daily sales summary computed via SQL SUM() and COUNT().
class DailySummary {
  final int dateKey;
  final DateTime date;
  final int saleCount;
  final int totalMinor;
  final int cashMinor;
  final int mobileMinor;
  final int creditMinor;

  const DailySummary({
    required this.dateKey,
    required this.date,
    required this.saleCount,
    required this.totalMinor,
    this.cashMinor = 0,
    this.mobileMinor = 0,
    this.creditMinor = 0,
  });

  String get formattedTotal => FormatNumber.fromMinorUnits(totalMinor);
  String get formattedCashTotal => FormatNumber.fromMinorUnits(cashMinor);
  String get formattedMobileTotal => FormatNumber.fromMinorUnits(mobileMinor);
  String get formattedCreditTotal => FormatNumber.fromMinorUnits(creditMinor);

  int minorForType(String type) {
    switch (PaymentType.normalize(type)) {
      case PaymentType.mobile:
        return mobileMinor;
      case PaymentType.credit:
        return creditMinor;
      case PaymentType.cash:
      default:
        return cashMinor;
    }
  }
}
