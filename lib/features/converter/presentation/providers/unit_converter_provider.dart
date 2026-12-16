import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/config/app_strings.dart';
import '../../data/converter_repository.dart';
import '../../data/currency_service.dart';
import '../../domain/unit_converter_engine.dart';
import '../../domain/unit_definitions.dart';
import '../../domain/unit_model.dart';

/// Provider managing unit converter categories, instant conversion,
/// shopkeeper packaging/custom units, favorites, history, and live/cached currency.
class UnitConverterProvider extends ChangeNotifier {
  final ConverterRepository _repository = ConverterRepository.instance;
  final CurrencyService _currencyService = CurrencyService();

  UnitCategoryId _selectedCategory = UnitCategoryId.weight;
  String _fromUnitId = 'kg';
  String _toUnitId = 'g';
  String _inputText = '1';

  List<ConversionHistoryItem> _history = [];
  List<FavoriteConversion> _favorites = [];
  List<CustomUnit> _customUnits = [];
  List<CustomPackaging> _customPackaging = [];

  final Map<UnitCategoryId, ({String fromId, String toId})> _lastUsedUnits = {};
  CachedExchangeRates? _currencyRates;
  bool _isCurrencyLoading = false;
  bool _initialized = false;
  Timer? _historyDebounce;

  UnitCategoryId get selectedCategory => _selectedCategory;
  String get fromUnitId => _fromUnitId;
  String get toUnitId => _toUnitId;
  String get inputText => _inputText;

  List<ConversionHistoryItem> get history => _history;
  List<FavoriteConversion> get favorites => _favorites;
  List<CustomUnit> get customUnits => _customUnits;
  List<CustomPackaging> get customPackaging => _customPackaging;
  CachedExchangeRates? get currencyRates => _currencyRates;
  bool get isCurrencyLoading => _isCurrencyLoading;

  List<UnitDefinition> get currentUnits {
    return UnitConverterEngine.getUnitsForCategory(
      _selectedCategory,
      customUnits: _customUnits,
      customPackaging: _customPackaging,
      currencyRatesFromUsd: _currencyRates?.rates,
    );
  }

  /// Filters unit categories by bilingual English/Myanmar name, subtitle, or unit match.
  List<UnitCategory> searchCategories(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    return UnitDefinitions.categories.where((cat) {
      if (query.isEmpty) return true;
      final myCatName = AppStrings.myanmarCategoryNameOrNull(cat.id);
      if (cat.name.toLowerCase().contains(query) ||
          (myCatName?.toLowerCase().contains(query) ?? false) ||
          cat.subtitle.toLowerCase().contains(query)) {
        return true;
      }
      final units = cat.id == UnitCategoryId.currency &&
              (_currencyRates?.rates.isNotEmpty ?? false)
          ? _currencyRates!.rates.keys.map(UnitDefinitions.currencyUnitForCode).toList()
          : (UnitDefinitions.standardUnits[cat.id] ?? const <UnitDefinition>[]);
      return units.any(
        (u) =>
            u.name.toLowerCase().contains(query) ||
            (AppStrings.myanmarUnitNameOrNull(u.id)?.toLowerCase().contains(query) ?? false) ||
            u.symbol.toLowerCase().contains(query),
      );
    }).toList();
  }

  UnitDefinition get fromUnit {
    final units = currentUnits;
    return units.firstWhere((u) => u.id == _fromUnitId, orElse: () => units.first);
  }

  UnitDefinition get toUnit {
    final units = currentUnits;
    return units.firstWhere(
      (u) => u.id == _toUnitId,
      orElse: () => units.length > 1 ? units[1] : units.first,
    );
  }

  double? get parsedInput {
    final cleaned = _inputText.replaceAll(',', '').trim();
    if (cleaned.isEmpty || cleaned == '-' || cleaned == '.') return null;
    return double.tryParse(cleaned);
  }

  double? get convertedValue {
    final val = parsedInput;
    if (val == null) return null;
    return UnitConverterEngine.convert(
      value: val,
      category: _selectedCategory,
      fromUnit: fromUnit,
      toUnit: toUnit,
      currencyRatesFromUsd: _currencyRates?.rates,
    );
  }

  String get formattedResult {
    if (parsedInput == null) return '0';
    return UnitConverterEngine.formatValue(convertedValue);
  }

  List<ConvertedUnitResult> get allUnitResults {
    final val = parsedInput ?? 0.0;
    return UnitConverterEngine.convertToAll(
      value: val,
      category: _selectedCategory,
      fromUnit: fromUnit,
      units: currentUnits,
      currencyRatesFromUsd: _currencyRates?.rates,
    );
  }

  bool get isCurrentFavorite {
    return _favorites.any(
      (f) =>
          f.category == _selectedCategory.name &&
          f.fromUnit == fromUnit.id &&
          f.toUnit == toUnit.id,
    );
  }

  /// Loads persisted favorites, history, custom units/packaging, and cached rates.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await reloadPersistedData();
  }

  Future<void> reloadPersistedData() async {
    try {
      _history = await _repository.getConversionHistory();
      _favorites = await _repository.getFavoriteConversions();
      _customUnits = await _repository.getCustomUnits();
      _customPackaging = await _repository.getCustomPackaging();
      _currencyRates = await _repository.getCachedExchangeRates('USD');
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading converter data: $e');
    }
  }

  void selectCategory(UnitCategoryId category, {String? fromId, String? toId}) {
    _selectedCategory = category;
    final units = currentUnits;
    final remembered = _lastUsedUnits[category];

    final candidateFrom = fromId ?? remembered?.fromId;
    final candidateTo = toId ?? remembered?.toId;

    _fromUnitId = (candidateFrom != null && units.any((u) => u.id == candidateFrom))
        ? candidateFrom
        : (category == UnitCategoryId.currency && units.any((u) => u.id == 'USD')
            ? 'USD'
            : units.first.id);

    if (candidateTo != null && units.any((u) => u.id == candidateTo)) {
      _toUnitId = candidateTo;
    } else if (category == UnitCategoryId.currency && units.any((u) => u.id == 'MMK')) {
      _toUnitId = 'MMK';
    } else {
      _toUnitId = units.length > 1 ? units[1].id : units.first.id;
    }

    _lastUsedUnits[category] = (fromId: _fromUnitId, toId: _toUnitId);

    if (category == UnitCategoryId.currency) {
      refreshCurrencyRates(forceRefresh: true);
    }
    notifyListeners();
  }

  void setFromUnit(String unitId) {
    _fromUnitId = unitId;
    _lastUsedUnits[_selectedCategory] = (fromId: _fromUnitId, toId: _toUnitId);
    notifyListeners();
  }

  void setToUnit(String unitId) {
    _toUnitId = unitId;
    _lastUsedUnits[_selectedCategory] = (fromId: _fromUnitId, toId: _toUnitId);
    notifyListeners();
  }

  void swapUnits() {
    final oldFrom = _fromUnitId;
    _fromUnitId = _toUnitId;
    _toUnitId = oldFrom;
    _lastUsedUnits[_selectedCategory] = (fromId: _fromUnitId, toId: _toUnitId);
    notifyListeners();
    _scheduleHistorySave();
  }

  void updateInput(String value) {
    _inputText = value;
    notifyListeners();
    _scheduleHistorySave();
  }

  void clearInput() {
    _inputText = '';
    _historyDebounce?.cancel();
    notifyListeners();
  }

  void _scheduleHistorySave() {
    _historyDebounce?.cancel();
    if (parsedInput == null || parsedInput == 0) return;
    _historyDebounce = Timer(const Duration(milliseconds: 1400), () {
      saveCurrentToHistory();
    });
  }

  Future<void> saveCurrentToHistory() async {
    final val = parsedInput;
    final res = convertedValue;
    if (val == null || res == null) return;

    final formatted = UnitConverterEngine.formatValue(res);
    if (_history.isNotEmpty) {
      final latest = _history.first;
      if (latest.category == _selectedCategory.name &&
          latest.inputValue == val &&
          latest.fromUnit == fromUnit.id &&
          latest.toUnit == toUnit.id) {
        return;
      }
    }

    final item = ConversionHistoryItem(
      category: _selectedCategory.name,
      inputValue: val,
      fromUnit: fromUnit.id,
      toUnit: toUnit.id,
      result: formatted,
      createdAt: DateTime.now(),
    );

    final id = await _repository.insertConversionHistory(item);
    _history.insert(
      0,
      ConversionHistoryItem(
        id: id,
        category: item.category,
        inputValue: item.inputValue,
        fromUnit: item.fromUnit,
        toUnit: item.toUnit,
        result: item.result,
        createdAt: item.createdAt,
      ),
    );
    notifyListeners();
  }

  Future<void> deleteHistoryItem(int id) async {
    await _repository.deleteConversionHistory(id);
    _history.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  Future<void> clearAllHistory() async {
    await _repository.clearConversionHistory();
    _history.clear();
    notifyListeners();
  }

  Future<void> toggleFavorite() async {
    final catName = _selectedCategory.name;
    final fId = fromUnit.id;
    final tId = toUnit.id;

    if (isCurrentFavorite) {
      await _repository.removeFavoriteConversion(
        category: catName,
        fromUnit: fId,
        toUnit: tId,
      );
      _favorites.removeWhere(
        (f) => f.category == catName && f.fromUnit == fId && f.toUnit == tId,
      );
    } else {
      final fav = FavoriteConversion(
        category: catName,
        fromUnit: fId,
        toUnit: tId,
        createdAt: DateTime.now(),
      );
      await _repository.addFavoriteConversion(fav);
      _favorites = await _repository.getFavoriteConversions();
    }
    notifyListeners();
  }

  Future<void> removeFavorite(FavoriteConversion fav) async {
    await _repository.removeFavoriteConversion(
      category: fav.category,
      fromUnit: fav.fromUnit,
      toUnit: fav.toUnit,
    );
    _favorites.removeWhere(
      (f) => f.category == fav.category && f.fromUnit == fav.fromUnit && f.toUnit == fav.toUnit,
    );
    notifyListeners();
  }

  Future<String?> addCustomUnit({
    required String name,
    required String symbol,
    required UnitCategoryId category,
    required String baseUnit,
    required double conversionFactor,
  }) async {
    final cleanName = name.trim();
    final cleanSymbol = symbol.trim();
    if (cleanName.isEmpty || cleanSymbol.isEmpty) {
      return 'Unit name and symbol are required.';
    }
    if (conversionFactor <= 0 || conversionFactor.isNaN || conversionFactor.isInfinite) {
      return 'Conversion factor must be greater than zero.';
    }

    final existingUnits = UnitConverterEngine.getUnitsForCategory(
      category,
      customUnits: _customUnits,
      customPackaging: _customPackaging,
    );
    if (existingUnits.any((u) => u.symbol.toLowerCase() == cleanSymbol.toLowerCase())) {
      return 'A unit with symbol "$cleanSymbol" already exists in this category.';
    }

    final unit = CustomUnit(
      name: cleanName,
      symbol: cleanSymbol,
      category: category.name,
      baseUnit: baseUnit,
      conversionFactor: conversionFactor,
      createdAt: DateTime.now(),
    );
    await _repository.insertCustomUnit(unit);
    _customUnits = await _repository.getCustomUnits();
    notifyListeners();
    return null;
  }

  Future<void> deleteCustomUnit(int id) async {
    await _repository.deleteCustomUnit(id);
    _customUnits.removeWhere((u) => u.id == id);
    notifyListeners();
  }

  Future<String?> saveCustomPackaging({
    int? editingId,
    required String name,
    required String parentUnit,
    required String childUnit,
    required double quantity,
  }) async {
    final err = UnitConverterEngine.validatePackagingRule(
      parentUnit: parentUnit,
      childUnit: childUnit,
      quantity: quantity,
      existing: _customPackaging,
      editingId: editingId,
    );
    if (err != null) return err;

    final pkg = CustomPackaging(
      id: editingId,
      name: name.trim().isEmpty ? parentUnit.trim() : name.trim(),
      parentUnit: parentUnit.trim(),
      childUnit: childUnit.trim(),
      quantity: quantity,
      createdAt: DateTime.now(),
    );
    if (editingId == null) {
      await _repository.insertCustomPackaging(pkg);
    } else {
      await _repository.updateCustomPackaging(pkg);
    }
    _customPackaging = await _repository.getCustomPackaging();
    notifyListeners();
    return null;
  }

  Future<void> deleteCustomPackaging(int id) async {
    await _repository.deleteCustomPackaging(id);
    _customPackaging.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  Future<bool> refreshCurrencyRates({bool forceRefresh = true}) async {
    _isCurrencyLoading = true;
    notifyListeners();

    final result = await _currencyService.getRates(forceRefresh: forceRefresh);
    if (result != null) {
      _currencyRates = result;
      if (_selectedCategory == UnitCategoryId.currency) {
        final units = currentUnits;
        if (!units.any((u) => u.id == _fromUnitId)) {
          _fromUnitId = units.any((u) => u.id == 'USD') ? 'USD' : units.first.id;
        }
        if (!units.any((u) => u.id == _toUnitId)) {
          _toUnitId = units.any((u) => u.id == 'MMK')
              ? 'MMK'
              : (units.length > 1 ? units[1].id : units.first.id);
        }
        _lastUsedUnits[_selectedCategory] = (fromId: _fromUnitId, toId: _toUnitId);
      }
    }
    _isCurrencyLoading = false;
    notifyListeners();
    return result != null && !result.isFromCache;
  }

  @override
  void dispose() {
    _historyDebounce?.cancel();
    super.dispose();
  }
}
