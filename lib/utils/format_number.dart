import 'package:intl/intl.dart';

/// Formats numbers cleanly for shopkeeper displays:
/// - Strips unnecessary trailing decimals (.0 / .00)
/// - Adds thousand commas to integer portion
/// - Prevents floating point artifacts (e.g. 0.30000000000000004 -> 0.3)
class FormatNumber {
  FormatNumber._();

  static final NumberFormat _formatterWithCommas = NumberFormat("#,##0.##########", "en_US");

  /// Formats a raw numeric string or double into a clean display representation.
  static String format(dynamic value) {
    if (value == null) return "0";

    double? number;
    if (value is num) {
      number = value.toDouble();
    } else if (value is String) {
      number = double.tryParse(value.replaceAll(',', ''));
      if (number == null) return value; // Return as-is if not parseable (e.g. error message)
    }

    if (number == null) return "0";
    if (number.isNaN) return "Error";
    if (number.isInfinite) return "Number too large";

    // Round to 10 decimal places to eliminate floating point representation quirks
    final double rounded = double.parse(number.toStringAsFixed(10));

    // If it's a whole number
    if (rounded == rounded.truncateToDouble()) {
      return NumberFormat("#,##0", "en_US").format(rounded.toInt());
    }

    // Format with commas and trimmed trailing zeros
    return _formatterWithCommas.format(rounded);
  }

  /// Scale factor for storing monetary values as exact integers (2 decimal places).
  static const int minorScale = 100;

  /// Converts a raw or comma-formatted numeric string into exact minor units (× 100)
  /// without floating-point rounding drift.
  static int toMinorUnits(String rawOrFormatted) {
    var cleaned = rawOrFormatted.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return 0;

    bool isNegative = false;
    if (cleaned.startsWith('-')) {
      isNegative = true;
      cleaned = cleaned.substring(1);
    } else if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    final parts = cleaned.split('.');
    final wholePart = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;

    int fracPart = 0;
    if (parts.length > 1 && parts[1].isNotEmpty) {
      final fracDigits = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
      if (fracDigits.isNotEmpty) {
        final padded = fracDigits.padRight(3, '0');
        fracPart = int.parse(padded.substring(0, 2));
        // Round half-up using the 3rd fractional digit
        if (int.parse(padded[2]) >= 5) {
          fracPart += 1;
        }
      }
    }

    final total = wholePart * minorScale + fracPart;
    return isNegative ? -total : total;
  }

  /// Formats an exact minor-unit integer (× 100) into a comma-separated display string.
  static String fromMinorUnits(int minor) {
    final isNegative = minor < 0;
    final absMinor = minor.abs();
    final whole = absMinor ~/ minorScale;
    final frac = absMinor % minorScale;

    final wholeFormatted = NumberFormat("#,##0", "en_US").format(whole);
    final sign = isNegative && absMinor > 0 ? '-' : '';
    if (frac == 0) {
      return '$sign$wholeFormatted';
    }
    final fracStr = frac % 10 == 0 ? '${frac ~/ 10}' : frac.toString().padLeft(2, '0');
    return '$sign$wholeFormatted.$fracStr';
  }

  /// Converts a local [DateTime] into a compact integer date key (`YYYYMMDD`).
  static int dateKeyFromDateTime(DateTime dt) {
    return dt.year * 10000 + dt.month * 100 + dt.day;
  }

  /// Converts an integer `YYYYMMDD` date key back into a local [DateTime].
  static DateTime dateTimeFromDateKey(int key) {
    return DateTime(key ~/ 10000, (key % 10000) ~/ 100, key % 100);
  }

  /// Formats byte count into a human-readable storage size string.
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
