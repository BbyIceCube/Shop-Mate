import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/unit_model.dart';
import '../utils/unit_definitions.dart';
import 'currency_http.dart';

/// Fetches live currency exchange rates from an external API and caches them in SQLite
/// for offline viewing. Never uses hardcoded exchange rates.
class CurrencyService {
  static const String _apiUrl = 'https://open.er-api.com/v6/latest/USD';
  static const String _baseCurrency = 'USD';

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Loads cached rates first, optionally refreshing from the network.
  Future<CachedExchangeRates?> getRates({bool forceRefresh = false}) async {
    final cached = await _dbHelper.getCachedExchangeRates(_baseCurrency);
    if (!forceRefresh && cached != null) {
      // Refresh in foreground only when explicitly requested or older than 12 hours
      final age = DateTime.now().difference(cached.updatedAt);
      if (age.inHours < 12) {
        return cached;
      }
    }

    final live = await fetchLiveRates();
    if (live != null) {
      return live;
    }

    return cached;
  }

  /// Requests fresh rates from the external API and persists them to SQLite.
  Future<CachedExchangeRates?> fetchLiveRates() async {
    try {
      final body = await fetchUrlText(_apiUrl);
      if (body == null || body.isEmpty) return null;

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['result'] != 'success') return null;

      final rawRates = decoded['rates'];
      if (rawRates is! Map<String, dynamic>) return null;

      final Map<String, double> filteredRates = {};
      for (final code in UnitDefinitions.currencyCodes) {
        final val = rawRates[code];
        if (val is num && val > 0) {
          filteredRates[code] = val.toDouble();
        }
      }

      if (filteredRates.isEmpty) return null;

      final now = DateTime.now();
      await _dbHelper.saveExchangeRates(
        baseCurrency: _baseCurrency,
        rates: filteredRates,
        updatedAt: now,
      );

      return CachedExchangeRates(
        baseCurrency: _baseCurrency,
        rates: filteredRates,
        updatedAt: now,
        isFromCache: false,
      );
    } catch (e) {
      debugPrint('Currency API fetch failed: $e');
      return null;
    }
  }
}
