import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/unit_model.dart';
import '../utils/unit_definitions.dart';
import 'currency_http.dart';

/// Fetches live currency exchange rates from the shop's Google Apps Script feed
/// and caches them in SQLite for offline viewing.
class CurrencyService {
  static const String _apiUrl =
      'https://script.google.com/macros/s/AKfycbxIe6Kpc0ZstmsFBw7y7lXhW5-f9v1qgQ5uGn0w8M11P9O6mKcsFU8XnWU6MdEFcjk/exec';
  static const String _baseCurrency = 'USD';

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Loads cached rates first, optionally refreshing from the network.
  Future<CachedExchangeRates?> getRates({bool forceRefresh = false}) async {
    final cached = await _dbHelper.getCachedExchangeRates(_baseCurrency);
    if (!forceRefresh && cached != null && cached.sourceUpdatedAt != null) {
      // Refresh in foreground when explicitly requested or older than 15 minutes
      final age = DateTime.now().difference(cached.updatedAt);
      if (age.inMinutes < 15) {
        return cached;
      }
    }

    final live = await fetchLiveRates();
    if (live != null) {
      return live;
    }

    return cached;
  }

  /// Parses an Apps Script JSON array of `{"currency": ..., "price": ..., "updated": ...}`
  /// items (priced in MMK per 1 unit) into USD-based conversion rates + the sheet date.
  @visibleForTesting
  static ({Map<String, double> rates, DateTime? sourceUpdatedAt})? parseRatesResponse(
    String body,
  ) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return null;

    final Map<String, double> mmkPrices = {};
    DateTime? latestSourceUpdatedAt;

    for (final entry in decoded) {
      if (entry is! Map) continue;
      final code = entry['currency']?.toString().trim().toUpperCase();
      if (code == null || !UnitDefinitions.currencyCodes.contains(code)) {
        continue;
      }

      final rawPrice = entry['price'];
      final double? price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');
      if (price != null && price.isFinite && price > 0) {
        mmkPrices[code] = price;
      }

      final rawUpdated = entry['updated']?.toString().trim();
      if (rawUpdated != null && rawUpdated.isNotEmpty) {
        final parsedDate = DateTime.tryParse(rawUpdated)?.toLocal();
        if (parsedDate != null &&
            (latestSourceUpdatedAt == null || parsedDate.isAfter(latestSourceUpdatedAt))) {
          latestSourceUpdatedAt = parsedDate;
        }
      }
    }

    final usdPriceInMmk = mmkPrices[_baseCurrency];
    if (usdPriceInMmk == null || usdPriceInMmk <= 0) return null;

    final Map<String, double> ratesFromUsd = {};
    for (final entry in mmkPrices.entries) {
      ratesFromUsd[entry.key] = usdPriceInMmk / entry.value;
    }
    ratesFromUsd[_baseCurrency] = 1.0;
    if (ratesFromUsd.isEmpty) return null;

    return (rates: ratesFromUsd, sourceUpdatedAt: latestSourceUpdatedAt);
  }

  /// Convenience wrapper returning only the normalized rate map.
  @visibleForTesting
  static Map<String, double>? parseRatesPayload(String body) {
    return parseRatesResponse(body)?.rates;
  }

  /// Requests fresh rates from the Apps Script endpoint and persists them to SQLite.
  Future<CachedExchangeRates?> fetchLiveRates() async {
    try {
      final body = await fetchUrlText(_apiUrl);
      if (body == null || body.isEmpty) return null;

      final parsed = parseRatesResponse(body);
      if (parsed == null || parsed.rates.isEmpty) return null;

      final now = DateTime.now();
      await _dbHelper.saveExchangeRates(
        baseCurrency: _baseCurrency,
        rates: parsed.rates,
        updatedAt: now,
        sourceUpdatedAt: parsed.sourceUpdatedAt,
      );

      return CachedExchangeRates(
        baseCurrency: _baseCurrency,
        rates: parsed.rates,
        updatedAt: now,
        sourceUpdatedAt: parsed.sourceUpdatedAt,
        isFromCache: false,
      );
    } catch (e) {
      debugPrint('Currency API fetch failed: $e');
      return null;
    }
  }
}
