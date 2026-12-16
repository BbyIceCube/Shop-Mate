import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/utils/format_number.dart';
import '../../../history/domain/history_model.dart';
import '../../data/standard_calculator_repository.dart';
import '../../domain/calculator_engine.dart';

/// State provider for the standalone Calculator mode (memory, saved results, and history)
/// completely separate from ShopMate's sales billing data and terms.
class StandardCalculatorProvider extends ChangeNotifier {
  StandardCalculatorRepository get _repository => StandardCalculatorRepository.instance;

  String _expression = '';
  String _result = '0';
  bool _hasEvaluated = false;

  double _memory = 0.0;
  final List<String> _memoryTerms = [];
  bool _isEditingMemory = false;

  List<HistoryModel> _recentSaved = [];
  List<HistoryModel> _history = [];
  int? _lastSavedId;
  String? _lastSavedKey;

  String? _feedbackMessage;
  bool _feedbackIsWarning = false;
  Timer? _feedbackTimer;

  String get expression => _expression;
  String get result => _result;
  bool get hasEvaluated => _hasEvaluated;
  double get memory => _memory;
  bool get hasMemory => _memory != 0.0;
  bool get hasMemoryTerms => _memoryTerms.isNotEmpty;
  List<HistoryModel> get recentSaved => _recentSaved;
  List<HistoryModel> get history => _history;
  String? get feedbackMessage => _feedbackMessage;
  bool get feedbackIsWarning => _feedbackIsWarning;

  bool get hasResultError =>
      _result == 'Error' ||
      _result == 'Cannot divide by zero' ||
      _result == 'Number too large';

  StandardCalculatorProvider() {
    loadSaved();
  }

  /// Loads up to 5 recent saved results and full standalone history.
  Future<void> loadSaved() async {
    try {
      _recentSaved = await _repository.getRecent(5);
      _history = await _repository.getAll();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading calculator history: $e');
    }
  }

  static bool _isBinaryOperator(String ch) =>
      ch == '+' || ch == '-' || ch == '×' || ch == '÷';

  String _currentNumberToken() {
    for (int i = _expression.length - 1; i >= 0; i--) {
      final ch = _expression[i];
      if (ch == '+' || ch == '×' || ch == '÷') {
        return _expression.substring(i + 1);
      }
      if (ch == '-') {
        final isUnary = i == 0 || _isBinaryOperator(_expression[i - 1]);
        if (!isUnary) {
          return _expression.substring(i + 1);
        }
      }
    }
    return _expression;
  }

  void _updateLiveResult() {
    if (_expression.isEmpty) {
      _result = '0';
      return;
    }
    final sanitized = CalculatorEngine.trimTrailingOperators(_expression);
    if (sanitized.isEmpty) {
      _result = '0';
      return;
    }
    _result = CalculatorEngine.evaluate(_expression);
  }

  void _showFeedback(String message, {bool isWarning = false}) {
    _feedbackTimer?.cancel();
    _feedbackMessage = message;
    _feedbackIsWarning = isWarning;
    notifyListeners();

    _feedbackTimer = Timer(const Duration(seconds: 2), () {
      _feedbackMessage = null;
      _feedbackIsWarning = false;
      notifyListeners();
    });
  }

  void appendDigit(String digit) {
    if (_hasEvaluated) {
      _expression = '';
      _result = '0';
      _hasEvaluated = false;
      _lastSavedId = null;
      _lastSavedKey = null;
    }
    if (_expression.endsWith('%')) {
      _expression += digit == '00' ? '×0' : '×$digit';
    } else if (digit == '00') {
      final currentToken = _currentNumberToken();
      if (_expression.isEmpty ||
          _isBinaryOperator(_expression[_expression.length - 1])) {
        _expression += '0';
      } else if (currentToken != '0' && currentToken != '-0') {
        _expression += '00';
      }
    } else {
      final currentToken = _currentNumberToken();
      if (currentToken == '0') {
        _expression = _expression.substring(0, _expression.length - 1) + digit;
      } else if (currentToken == '-0') {
        _expression = '${_expression.substring(0, _expression.length - 1)}$digit';
      } else {
        _expression += digit;
      }
    }
    _updateLiveResult();
    notifyListeners();
  }

  void appendDecimal() {
    if (_hasEvaluated) {
      _expression = '0';
      _result = '0';
      _hasEvaluated = false;
      _lastSavedId = null;
      _lastSavedKey = null;
    }
    if (_currentNumberToken().contains('.')) {
      _showFeedback('Decimal already added', isWarning: true);
      return;
    }
    if (_expression.endsWith('%')) {
      _expression += '×0.';
    } else if (_expression.isEmpty ||
        _isBinaryOperator(_expression[_expression.length - 1])) {
      _expression += '0.';
    } else {
      _expression += '.';
    }
    _updateLiveResult();
    notifyListeners();
  }

  void appendOperator(String op) {
    if (_hasEvaluated) {
      final numStr = _result.replaceAll(',', '');
      _expression = double.tryParse(numStr) != null ? numStr : '';
      _hasEvaluated = false;
      _lastSavedId = null;
      _lastSavedKey = null;
    }
    if (_expression.isEmpty) {
      if (op == '-') {
        _expression = '-';
        _updateLiveResult();
        notifyListeners();
      } else {
        _showFeedback('Enter a number first', isWarning: true);
      }
      return;
    }
    final last = _expression[_expression.length - 1];
    if (_isBinaryOperator(last)) {
      if (op == '-' && (last == '×' || last == '÷')) {
        _expression += '-';
      } else if (_expression.length >= 2 &&
          last == '-' &&
          _isBinaryOperator(_expression[_expression.length - 2])) {
        _expression = _expression.substring(0, _expression.length - 2) + op;
      } else if (!(_expression.length == 1 && last == '-')) {
        _expression = _expression.substring(0, _expression.length - 1) + op;
      }
    } else {
      if (last == '.') {
        _expression = _expression.substring(0, _expression.length - 1);
      }
      if (_expression.isNotEmpty) {
        _expression += op;
      }
    }
    _updateLiveResult();
    notifyListeners();
  }

  void appendPercentage() {
    if (_hasEvaluated) {
      final numStr = _result.replaceAll(',', '');
      if (double.tryParse(numStr) == null) return;
      _expression = numStr;
      _hasEvaluated = false;
      _lastSavedId = null;
      _lastSavedKey = null;
    }
    if (_expression.isEmpty) return;
    final last = _expression[_expression.length - 1];
    if (!RegExp(r'[0-9]').hasMatch(last)) return;
    _expression += '%';
    _updateLiveResult();
    notifyListeners();
  }

  void deleteLast() {
    if (_hasEvaluated) {
      _hasEvaluated = false;
    }
    if (_expression.isEmpty) {
      _result = '0';
      notifyListeners();
      return;
    }
    _expression = _expression.substring(0, _expression.length - 1);
    _updateLiveResult();
    notifyListeners();
  }

  void clear() {
    _expression = '';
    _result = '0';
    _hasEvaluated = false;
    _isEditingMemory = false;
    _lastSavedId = null;
    _lastSavedKey = null;
    notifyListeners();
  }

  void allClear() {
    _expression = '';
    _result = '0';
    _hasEvaluated = false;
    _memory = 0.0;
    _memoryTerms.clear();
    _isEditingMemory = false;
    _lastSavedId = null;
    _lastSavedKey = null;
    _showFeedback('All Cleared');
  }

  double? _extractCurrentNumericValue() {
    if (_expression.isNotEmpty) {
      final evalResult = CalculatorEngine.evaluate(_expression);
      if (evalResult == 'Error' ||
          evalResult == 'Cannot divide by zero' ||
          evalResult == 'Number too large') {
        return null;
      }
      return double.tryParse(evalResult.replaceAll(',', ''));
    }
    if (hasResultError) return null;
    return double.tryParse(_result.replaceAll(',', ''));
  }

  void memoryAdd() => _applyMemoryDelta(isAdd: true);
  void memorySubtract() => _applyMemoryDelta(isAdd: false);

  void _applyMemoryDelta({required bool isAdd}) {
    final currentVal = _extractCurrentNumericValue();
    if (currentVal == null || currentVal == 0.0) {
      if (hasMemory) {
        memoryRecall();
        _hasEvaluated = true;
        _showFeedback('M: ${FormatNumber.format(_memory)}');
      } else {
        _showFeedback('Enter a number first', isWarning: true);
      }
      return;
    }
    final signedVal = isAdd ? currentVal : -currentVal;
    _memory += signedVal;
    final formattedAbs = FormatNumber.format(signedVal.abs());
    if (_memoryTerms.isEmpty) {
      _memoryTerms.add(signedVal < 0 ? '-$formattedAbs' : formattedAbs);
    } else {
      _memoryTerms.add(signedVal < 0 ? '-$formattedAbs' : '+$formattedAbs');
    }
    _expression = '';
    _result = FormatNumber.format(_memory);
    _hasEvaluated = true;
    _lastSavedId = null;
    _lastSavedKey = null;
    notifyListeners();
  }

  void memoryRecall() {
    if (!hasMemory) return;
    final memText = _memory == _memory.truncateToDouble()
        ? _memory.toInt().toString()
        : _memory.toString();
    if (_hasEvaluated || _expression.isEmpty) {
      _expression = memText;
      _hasEvaluated = false;
    } else {
      _expression += memText;
    }
    _updateLiveResult();
    notifyListeners();
  }

  void recallMemoryExpression() {
    if (_memoryTerms.isEmpty && _memory == 0.0) return;
    _expression = _memoryTerms.isNotEmpty
        ? _memoryTerms.join('')
        : (_memory == _memory.truncateToDouble()
            ? _memory.toInt().toString()
            : _memory.toString());
    if (_expression.startsWith('+')) {
      _expression = _expression.substring(1);
    }
    _hasEvaluated = false;
    _isEditingMemory = true;
    _updateLiveResult();
    notifyListeners();
  }

  void memoryClear() {
    _memory = 0.0;
    _memoryTerms.clear();
    _isEditingMemory = false;
    _showFeedback('Memory Cleared');
  }

  Future<void> evaluate() async {
    if (_expression.trim().isEmpty) {
      if (_hasEvaluated && !hasResultError && (_result != '0' || hasMemory)) {
        final fallbackExpr = _memoryTerms.isNotEmpty
            ? _memoryTerms.join('')
            : _result.replaceAll(',', '');
        _expression = fallbackExpr.startsWith('+')
            ? fallbackExpr.substring(1)
            : fallbackExpr;
      } else {
        _showFeedback('Enter a calculation first', isWarning: true);
        return;
      }
    }

    final cleanedExpr = CalculatorEngine.trimTrailingOperators(_expression);
    if (cleanedExpr.isEmpty) {
      _expression = '';
      _result = '0';
      _showFeedback('Enter a calculation first', isWarning: true);
      return;
    }
    _expression = cleanedExpr;

    final evaluated = CalculatorEngine.evaluate(_expression);
    _result = evaluated;
    _hasEvaluated = true;

    if (hasResultError) {
      _showFeedback(evaluated == 'Error' ? 'Invalid expression' : evaluated, isWarning: true);
      return;
    }

    if (_isEditingMemory) {
      final newVal = _extractCurrentNumericValue();
      _isEditingMemory = false;
      if (newVal != null) {
        _memory = newVal;
        _memoryTerms
          ..clear()
          ..add(_expression);
        _showFeedback('M: ${FormatNumber.format(_memory)} Updated ✓');
        return;
      }
      notifyListeners();
      return;
    }

    notifyListeners();

    final key = '$_expression=$_result';
    if (_lastSavedKey == key && _lastSavedId != null && _history.any((e) => e.id == _lastSavedId)) {
      return;
    }
    final id = await _repository.insert(
      HistoryModel(
        expression: _expression,
        result: _result,
        createdAt: DateTime.now(),
      ),
    );
    _lastSavedId = id;
    _lastSavedKey = key;
    await loadSaved();
  }

  void restoreSaved(HistoryModel item) {
    _expression = item.expression;
    _result = item.result;
    _hasEvaluated = true;
    _isEditingMemory = false;
    _lastSavedId = item.id;
    _lastSavedKey = '${item.expression}=${item.result}';
    notifyListeners();
  }

  Future<void> deleteHistoryItem(int id) async {
    await _repository.deleteOne(id);
    if (_lastSavedId == id) {
      _lastSavedId = null;
      _lastSavedKey = null;
    }
    await loadSaved();
  }

  Future<void> clearAllHistory() async {
    await _repository.deleteAll();
    _lastSavedId = null;
    _lastSavedKey = null;
    await loadSaved();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }
}
