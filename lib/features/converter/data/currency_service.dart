import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../domain/unit_model.dart';
import 'converter_repository.dart';
import 'currency_http.dart';

/// Fetches live currency exchange rates from the shop's Google Apps Script feed
/// and caches them in SQLite for offline viewing.
class CurrencyService {
  static const String _apiUrl =
      'https://script.google.com/macros/s/AKfycbzNSQbpC8Wkh1-5iugEz7TONM5GJH8cEINsUNdWzkQMeX5zSD-Y0GZy3oL0NcRq7zvV/exec';
  static const String _baseCurrency = 'USD';

  final ConverterRepository _repository = ConverterRepository.instance;

  /// Loads cached rates first, optionally refreshing from the network.
  Future<CachedExchangeRates?> getRates({bool forceRefresh = false}) async {
    final cached = await _repository.getCachedExchangeRates(_baseCurrency);
    if (!forceRefresh && cached != null && cached.sourceUpdatedAt != null) {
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

  static ({String code, double multiplier})? _parseCurrencyEntry(dynamic raw) {
    final text = raw?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final withAmount = RegExp(r'^([0-9]+(?:[.,][0-9]+)?)\s*([A-Za-z]{2,10})$').firstMatch(text);
    if (withAmount != null) {
      final mult = double.tryParse(withAmount.group(1)!.replaceAll(',', ''));
      final code = withAmount.group(2)!.toUpperCase();
      if (mult != null && mult > 0) {
        return (code: code, multiplier: mult);
      }
    }

    final codeOnly = RegExp(r'^([A-Za-z]{2,10})$').firstMatch(text);
    if (codeOnly != null) {
      return (code: codeOnly.group(1)!.toUpperCase(), multiplier: 1.0);
    }
    return null;
  }

  static ({double amount, String? quoteCode})? _parsePriceEntry(dynamic raw) {
    if (raw is num) {
      final v = raw.toDouble();
      return (v.isFinite && v > 0) ? (amount: v, quoteCode: null) : null;
    }
    final text = raw?.toString().trim();
    if (text == null || text.isEmpty) return null;

    final match = RegExp(r'([0-9][0-9,]*(?:\.[0-9]+)?)\s*([A-Za-z]{2,10})?').firstMatch(text);
    if (match == null) return null;

    final amount = double.tryParse(match.group(1)!.replaceAll(',', ''));
    if (amount == null || !amount.isFinite || amount <= 0) return null;

    final quote = match.group(2)?.trim().toUpperCase();
    return (amount: amount, quoteCode: (quote != null && quote.isNotEmpty) ? quote : null);
  }

  static DateTime? _parseSheetDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final dmyMatch = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})$').firstMatch(trimmed);
    if (dmyMatch != null) {
      final day = int.tryParse(dmyMatch.group(1)!);
      final month = int.tryParse(dmyMatch.group(2)!);
      final yearRaw = int.tryParse(dmyMatch.group(3)!);
      if (day != null && month != null && yearRaw != null) {
        final year = yearRaw < 100 ? 2000 + yearRaw : yearRaw;
        if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
          return DateTime(year, month, day);
        }
      }
    }

    return DateTime.tryParse(trimmed)?.toLocal();
  }

  /// Parses an Apps Script JSON array of `{"currency": ..., "price": ..., "updated": ...}`
  /// items (such as `{"currency":"1 USD","price":"5380 MMK","updated":"15-12-26"}`)
  /// into USD-based conversion rates + the sheet date, preserving sheet row order.
  @visibleForTesting
  static ({Map<String, double> rates, DateTime? sourceUpdatedAt})? parseRatesResponse(
    String body,
  ) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return null;

    final Map<String, double> quotePrices = {};
    String? detectedQuoteCurrency;
    DateTime? latestSourceUpdatedAt;

    for (final entry in decoded) {
      if (entry is! Map) continue;
      final parsedCurrency = _parseCurrencyEntry(entry['currency']);
      if (parsedCurrency == null) continue;

      final parsedPrice = _parsePriceEntry(entry['price']);
      if (parsedPrice != null) {
        quotePrices[parsedCurrency.code] = parsedPrice.amount / parsedCurrency.multiplier;
        detectedQuoteCurrency ??= parsedPrice.quoteCode;
      }

      final rawUpdated = entry['updated']?.toString().trim();
      if (rawUpdated != null && rawUpdated.isNotEmpty) {
        final parsedDate = _parseSheetDate(rawUpdated);
        if (parsedDate != null &&
            (latestSourceUpdatedAt == null || parsedDate.isAfter(latestSourceUpdatedAt))) {
          latestSourceUpdatedAt = parsedDate;
        }
      }
    }

    if (quotePrices.isEmpty) return null;

    final implicitQuote = detectedQuoteCurrency ?? (!quotePrices.containsKey('MMK') ? 'MMK' : null);
    if (implicitQuote != null && !quotePrices.containsKey(implicitQuote)) {
      quotePrices[implicitQuote] = 1.0;
    }

    final referencePrice = quotePrices[_baseCurrency] ?? quotePrices.values.first;
    if (referencePrice <= 0) return null;

    final Map<String, double> normalizedRates = {};
    for (final entry in quotePrices.entries) {
      normalizedRates[entry.key] = referencePrice / entry.value;
    }
    if (normalizedRates.isEmpty) return null;

    return (rates: normalizedRates, sourceUpdatedAt: latestSourceUpdatedAt);
  }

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
      await _repository.saveExchangeRates(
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
