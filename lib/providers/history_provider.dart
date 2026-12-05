import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/history_model.dart';

/// Provider managing SQLite-aggregated daily summaries, per-date sales, and deletion.
class HistoryProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  List<HistoryModel> _history = [];
  List<DailySummary> _dailySummaries = [];
  List<HistoryModel> _dateSales = [];
  int _dbSizeBytes = 0;
  bool _isLoading = false;

  List<HistoryModel> get history => _history;
  List<DailySummary> get dailySummaries => _dailySummaries;
  List<HistoryModel> get dateSales => _dateSales;
  int get dbSizeBytes => _dbSizeBytes;
  bool get isLoading => _isLoading;

  /// Loads lightweight SQL-aggregated daily summaries and DB storage size.
  Future<void> loadSummaries() async {
    _isLoading = true;
    notifyListeners();

    try {
      _dailySummaries = await _dbHelper.getDailySummaries();
      _dbSizeBytes = await _dbHelper.getDatabaseSizeBytes();
    } catch (e) {
      debugPrint('Error loading daily summaries: $e');
      _dailySummaries = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads all sales for a specific [dateKey] (`YYYYMMDD`) using the covering index.
  Future<void> loadByDate(int dateKey) async {
    _isLoading = true;
    notifyListeners();

    try {
      _dateSales = await _dbHelper.getByDate(dateKey);
    } catch (e) {
      debugPrint('Error loading sales for $dateKey: $e');
      _dateSales = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads all history items from SQLite.
  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();

    try {
      _history = await _dbHelper.getAll();
      _dailySummaries = await _dbHelper.getDailySummaries();
      _dbSizeBytes = await _dbHelper.getDatabaseSizeBytes();
    } catch (e) {
      debugPrint('Error loading full history: $e');
      _history = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates an existing history record in SQLite and local state.
  Future<void> updateOne(HistoryModel updated) async {
    try {
      await _dbHelper.update(updated);
      final index = _history.indexWhere((item) => item.id == updated.id);
      if (index != -1) {
        _history[index] = updated;
      }
      final dateIdx = _dateSales.indexWhere((item) => item.id == updated.id);
      if (dateIdx != -1) {
        _dateSales[dateIdx] = updated;
      }
      _dailySummaries = await _dbHelper.getDailySummaries();
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating history record: $e');
    }
  }

  /// Deletes a single history record by [id] and refreshes daily summaries.
  Future<void> deleteOne(int id) async {
    try {
      await _dbHelper.delete(id);
      _history.removeWhere((item) => item.id == id);
      _dateSales.removeWhere((item) => item.id == id);
      _dailySummaries = await _dbHelper.getDailySummaries();
      _dbSizeBytes = await _dbHelper.getDatabaseSizeBytes();
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting history record: $e');
    }
  }

  /// Deletes all sales for a specific [dateKey] (`YYYYMMDD`) and vacuums storage.
  Future<void> deleteByDate(int dateKey) async {
    try {
      await _dbHelper.deleteByDate(dateKey);
      _history.removeWhere((item) => item.dateKey == dateKey);
      _dateSales.clear();
      _dailySummaries = await _dbHelper.getDailySummaries();
      _dbSizeBytes = await _dbHelper.getDatabaseSizeBytes();
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting date history: $e');
    }
  }

  /// Clears all calculation history records from SQLite and vacuums storage.
  Future<void> deleteAll() async {
    try {
      await _dbHelper.deleteAll();
      _history.clear();
      _dateSales.clear();
      _dailySummaries.clear();
      _dbSizeBytes = await _dbHelper.getDatabaseSizeBytes();
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing all history: $e');
    }
  }
}
