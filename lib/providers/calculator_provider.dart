import 'dart:async';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/history_model.dart';
import '../services/calculator_engine.dart';
import '../utils/format_number.dart';

/// Provider managing active calculator input, live arithmetic evaluation,
/// shop memory accumulator, and manual SQLite persistence on SAVE.
class CalculatorProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  String _expression = "";
  String _result = "0";
  double _memory = 0.0;
  final List<String> _memoryTerms = [];
  bool _hasEvaluated = false;
  bool _isEditingMemory = false;
  String _paidInput = "";
  bool _isPaidFocused = false;
  String _lastUsedPaymentType = PaymentType.cash;
  String _selectedPaymentType = PaymentType.cash;
  bool _showPaymentTypeSelector = false;
  bool _hasExplicitPaymentPreference = false;
  int? _cursorOffset;
  String? _lastSavedKey;
  HistoryModel? _editingItem;
  String? _feedbackMessage;
  bool _feedbackIsWarning = false;
  Timer? _feedbackTimer;

  List<HistoryModel> _recentSaved = [];

  // Getters
  String get expression => _expression;
  String get result => _result;
  double get memory => _memory;
  bool get hasMemory => _memory != 0.0;
  bool get hasMemoryTerms => _memoryTerms.isNotEmpty;
  bool get hasEvaluated => _hasEvaluated;
  bool get isEditing => _editingItem != null;
  String get paidInput => _paidInput;
  bool get isPaidFocused => _isPaidFocused;
  String get selectedPaymentType => _selectedPaymentType;
  String get lastUsedPaymentType => _lastUsedPaymentType;
  bool get showPaymentTypeSelector => _showPaymentTypeSelector;
  int? get cursorOffset => _cursorOffset;
  String? get feedbackMessage => _feedbackMessage;
  bool get feedbackIsWarning => _feedbackIsWarning;
  List<HistoryModel> get recentSaved => _recentSaved;

  bool get _hasResultError =>
      _result == "Error" ||
      _result == "Cannot divide by zero" ||
      _result == "Number too large";

  bool get canShowPaidOption {
    if (!_hasEvaluated || _hasResultError) return false;
    return _expression.isNotEmpty || _paidInput.isNotEmpty;
  }

  /// Exact integer minor units for entered cash received (null if empty).
  int? get paidMinor {
    final cleaned = _paidInput.replaceAll(',', '').trim();
    if (cleaned.isEmpty || cleaned == '.') return null;
    return FormatNumber.toMinorUnits(cleaned);
  }

  /// Exact integer minor units for change (positive/zero) or short (negative).
  int? get changeMinor {
    if (!canShowPaidOption) return null;
    final p = paidMinor;
    if (p == null) return null;
    final total = FormatNumber.toMinorUnits(_result);
    return p - total;
  }

  CalculatorProvider() {
    loadRecentSaved();
  }

  /// Loads the 3 most recently saved calculations from SQLite.
  Future<void> loadRecentSaved() async {
    try {
      _recentSaved = await _dbHelper.getRecent(3);
      if (!_hasExplicitPaymentPreference && _recentSaved.isNotEmpty) {
        _lastUsedPaymentType = PaymentType.normalize(_recentSaved.first.paymentType);
        if (!_showPaymentTypeSelector && _editingItem == null) {
          _selectedPaymentType = _lastUsedPaymentType;
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading recent calculations: $e');
    }
  }

  /// Updates the active cursor position inside the expression text field.
  void setCursorOffset(int? offset) {
    if (offset == null) {
      _cursorOffset = null;
      return;
    }
    _cursorOffset = offset.clamp(0, _expression.length);
  }

  /// Switches expression into active edit mode when the user taps the expression field.
  void focusExpressionForEdit() {
    _isPaidFocused = false;
    if (_hasEvaluated) {
      _hasEvaluated = false;
    }
    notifyListeners();
  }

  /// Switches result into active big-font focus when the user taps the result field.
  void focusResultForEdit() {
    _isPaidFocused = false;
    if (!_hasEvaluated) {
      _hasEvaluated = true;
    }
    notifyListeners();
  }

  /// Activates the Paid cash-received input beside the evaluated result.
  void focusPaidInput() {
    if (!canShowPaidOption) return;
    _isPaidFocused = true;
    notifyListeners();
  }

  /// Updates the Paid cash-received field with validation.
  void updatePaidInput(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (sanitized != value) {
      showWarning("Invalid key");
    }
    final cleaned = sanitized.replaceAll(',', '');
    if ('.'.allMatches(cleaned).length > 1) {
      showWarning("Decimal already added");
      notifyListeners();
      return;
    }
    _paidInput = cleaned;
    _isPaidFocused = true;
    notifyListeners();
  }

  /// Clears only the Paid cash-received input.
  void clearPaidInput() {
    _paidInput = "";
    _isPaidFocused = false;
    notifyListeners();
  }

  /// Displays a floating warning pill over the calculator display.
  void showWarning(String message) {
    _showFeedback(message, isWarning: true);
  }

  /// Updates the expression directly from text field input, rejecting invalid keys with a warning.
  void updateExpression(String newExpr) {
    final normalized = newExpr.replaceAll('*', '×').replaceAll('/', '÷');
    final sanitized = normalized.replaceAll(RegExp(r'[^0-9.+\-×÷]'), '');
    if (sanitized != normalized) {
      showWarning("Invalid key");
    }
    if (_expression == sanitized) {
      notifyListeners();
      return;
    }
    _expression = sanitized;
    _hasEvaluated = false;
    _lastSavedKey = null;
    _updateLiveResult();
    notifyListeners();
  }

  /// Updates the expression/result when editing the result text field directly.
  void updateResult(String newResult) {
    final sanitized = newResult.replaceAll(RegExp(r'[^0-9.,\-]'), '');
    if (sanitized != newResult) {
      showWarning("Invalid key");
    }
    final cleaned = sanitized.replaceAll(',', '');
    _result = sanitized.isEmpty ? "0" : sanitized;
    _expression = cleaned;
    _hasEvaluated = false;
    _lastSavedKey = null;
    notifyListeners();
  }

  /// Appends a digit ('0'-'9', '00') with shopkeeper entry rules.
  void appendDigit(String digit) {
    if (_isPaidFocused) {
      if (digit == '00') {
        if (_paidInput.isEmpty) {
          _paidInput = '0';
        } else if (_paidInput != '0') {
          _paidInput += '00';
        }
      } else {
        _paidInput = _paidInput == '0' ? digit : _paidInput + digit;
      }
      notifyListeners();
      return;
    }

    if (_hasEvaluated) {
      // Starting new customer calculation after previous bill was completed
      _resetBillState();
    }

    if (_cursorOffset != null && _cursorOffset! < _expression.length) {
      final pos = _cursorOffset!.clamp(0, _expression.length);
      _expression = _expression.substring(0, pos) + digit + _expression.substring(pos);
      _cursorOffset = pos + digit.length;
      _updateLiveResult();
      notifyListeners();
      return;
    }

    if (digit == '00') {
      if (_expression.isEmpty || _isLastCharOperator()) {
        _expression += '0';
      } else {
        final currentToken = _getCurrentNumberToken();
        if (currentToken != '0') {
          _expression += '00';
        }
      }
    } else {
      // If current token is a single '0', replace it (e.g. prevent "05")
      final currentToken = _getCurrentNumberToken();
      if (currentToken == '0') {
        _expression = _expression.substring(0, _expression.length - 1) + digit;
      } else {
        _expression += digit;
      }
    }
    _cursorOffset = _expression.length;

    _updateLiveResult();
    notifyListeners();
  }

  /// Appends a decimal point '.' safely.
  void appendDecimal() {
    if (_isPaidFocused) {
      if (_paidInput.contains('.')) {
        showWarning("Decimal already added");
        return;
      }
      _paidInput = _paidInput.isEmpty ? '0.' : '$_paidInput.';
      notifyListeners();
      return;
    }

    if (_hasEvaluated) {
      _resetBillState(initialExpression: "0");
    }

    if (_cursorOffset != null && _cursorOffset! < _expression.length) {
      final pos = _cursorOffset!.clamp(0, _expression.length);
      final tokenAroundCursor = _getTokenAt(pos);
      if (tokenAroundCursor.contains('.')) {
        showWarning("Decimal already added");
        return;
      }
      _expression = '${_expression.substring(0, pos)}.${_expression.substring(pos)}';
      _cursorOffset = pos + 1;
      _updateLiveResult();
      notifyListeners();
      return;
    }

    final currentToken = _getCurrentNumberToken();
    if (currentToken.contains('.')) {
      showWarning("Decimal already added");
      return; // Already has decimal in current number token
    }

    if (_expression.isEmpty || _isLastCharOperator()) {
      _expression += '0.';
    } else {
      _expression += '.';
    }
    _cursorOffset = _expression.length;

    _updateLiveResult();
    notifyListeners();
  }

  /// Appends an operator ('+', '-', '×', '÷') with replacement rules.
  void appendOperator(String op) {
    _isPaidFocused = false;
    if (_hasEvaluated) {
      // Continue chaining calculation from previous result
      final numStr = _result.replaceAll(',', '');
      if (double.tryParse(numStr) != null) {
        _expression = numStr;
      }
      _paidInput = "";
      _hasEvaluated = false;
      if (_editingItem == null) {
        _showPaymentTypeSelector = false;
        _selectedPaymentType = _lastUsedPaymentType;
      }
      _lastSavedKey = null;
      _cursorOffset = null;
    }

    if (_cursorOffset != null && _cursorOffset! < _expression.length) {
      final pos = _cursorOffset!.clamp(0, _expression.length);
      _expression = _expression.substring(0, pos) + op + _expression.substring(pos);
      _cursorOffset = pos + op.length;
      _updateLiveResult();
      notifyListeners();
      return;
    }

    if (_expression.isEmpty) {
      if (op == '-') {
        _expression = '-';
        _cursorOffset = _expression.length;
        notifyListeners();
      } else {
        showWarning("Enter a number first");
      }
      return;
    }

    if (_expression == '-' && op != '-') {
      showWarning("Enter a number first");
      return;
    }

    // Check if the last character is already an operator
    if (_isLastCharOperator()) {
      // Replace with new operator
      _expression = _expression.substring(0, _expression.length - 1) + op;
    } else if (_expression.endsWith('.')) {
      _expression = _expression.substring(0, _expression.length - 1) + op;
    } else {
      _expression += op;
    }
    _cursorOffset = _expression.length;

    _updateLiveResult();
    notifyListeners();
  }

  /// Deletes the character before the cursor (or last character) safely (DEL).
  void deleteLast() {
    if (_isPaidFocused) {
      if (_paidInput.isNotEmpty) {
        _paidInput = _paidInput.substring(0, _paidInput.length - 1);
        notifyListeners();
      }
      return;
    }

    if (_hasEvaluated) {
      _hasEvaluated = false;
      _lastSavedKey = null;
    }

    if (_expression.isNotEmpty) {
      if (_cursorOffset != null && _cursorOffset! < _expression.length) {
        final pos = _cursorOffset!.clamp(0, _expression.length);
        if (pos > 0) {
          _expression = _expression.substring(0, pos - 1) + _expression.substring(pos);
          _cursorOffset = pos - 1;
        }
      } else {
        _expression = _expression.substring(0, _expression.length - 1);
        _cursorOffset = _expression.length;
      }
      if (_expression.isEmpty) {
        _result = "0";
      } else {
        _updateLiveResult();
      }
      notifyListeners();
    }
  }

  /// Clears the entire current expression, result, and paid field (C). Memory is retained.
  void clear() {
    _resetBillState();
    _isEditingMemory = false;
    notifyListeners();
  }

  /// Clears the current expression, result, paid field, and memory accumulator (AC).
  void allClear() {
    _resetBillState();
    _memory = 0.0;
    _memoryTerms.clear();
    _isEditingMemory = false;
    _showFeedback("All Cleared");
  }

  /// Evaluates the expression (=).
  /// Only calculates and displays result. Does NOT auto-save.
  /// If currently editing M+ expression, updates M+ memory with the new result.
  void evaluate() {
    if (_expression.trim().isEmpty) {
      showWarning("Enter a calculation first");
      return;
    }

    final evaluated = CalculatorEngine.evaluate(_expression);
    _result = evaluated;
    _hasEvaluated = true;
    _isPaidFocused = false;
    _cursorOffset = null;

    if (evaluated == "Cannot divide by zero" ||
        evaluated == "Error" ||
        evaluated == "Number too large") {
      showWarning(evaluated == "Error" ? "Invalid expression" : evaluated);
      return;
    }

    if (_isEditingMemory) {
      final newVal = _extractCurrentNumericValue();
      if (newVal != null) {
        _memory = newVal;
        _memoryTerms
          ..clear()
          ..add(_expression);
        _isEditingMemory = false;
        _showFeedback("M: ${FormatNumber.format(_memory)} Updated ✓");
        return;
      }
      _isEditingMemory = false;
    }

    notifyListeners();
  }

  /// Evaluates if needed and rejects empty or invalid calculations before saving.
  bool _validateBillForSave() {
    if (!_hasEvaluated && _expression.trim().isNotEmpty) {
      evaluate();
    }

    if (_result == "0" && _expression.isEmpty) {
      showWarning("Nothing to save");
      return false;
    }

    if (_hasResultError) {
      showWarning("Cannot save invalid bill");
      return false;
    }

    return true;
  }

  String _buildBillKey(
    String expression,
    String result,
    int? paidMinorValue,
    int? changeMinorValue,
    String paymentType,
  ) {
    return "$expression=$result|p=$paidMinorValue|c=$changeMinorValue|t=$paymentType";
  }

  /// Validates the current bill and opens the floating payment-type selector.
  /// Data is persisted to SQLite only after a payment method is selected.
  Future<bool> save() async {
    if (!_validateBillForSave()) return false;

    _selectedPaymentType = _editingItem != null
        ? PaymentType.normalize(_selectedPaymentType)
        : _lastUsedPaymentType;
    _showPaymentTypeSelector = true;
    _clearFeedbackState();
    notifyListeners();
    return true;
  }

  /// Selects a payment type (`cash`, `mobile`, `credit`), closes the floating
  /// payment selector, commits the bill into SQLite, and displays "Bill Saved ✓".
  Future<bool> selectPaymentType(String type) async {
    final normalized = PaymentType.normalize(type);
    _selectedPaymentType = normalized;
    _lastUsedPaymentType = normalized;
    _hasExplicitPaymentPreference = true;
    _showPaymentTypeSelector = false;

    if (!_validateBillForSave()) return false;

    final expressionToSave = _expression.isEmpty ? _result : _expression;
    final pMinor = paidMinor;
    final cMinor = pMinor != null ? pMinor - FormatNumber.toMinorUnits(_result) : null;
    final key = _buildBillKey(expressionToSave, _result, pMinor, cMinor, normalized);

    if (_lastSavedKey == key && _editingItem != null) {
      _showFeedback("Bill Saved ✓");
      return true;
    }

    final model = HistoryModel(
      expression: expressionToSave,
      result: _result,
      paidMinor: pMinor,
      changeMinor: cMinor,
      paymentType: normalized,
      createdAt: DateTime.now(),
    );

    try {
      if (_editingItem != null && _editingItem!.id != null) {
        final updated = _editingItem!.copyWith(
          expression: expressionToSave,
          result: _result,
          paidMinor: pMinor,
          changeMinor: cMinor,
          clearPaymentDetails: pMinor == null,
          paymentType: normalized,
        );
        await _dbHelper.update(updated);
        _editingItem = updated;
        _lastSavedKey = key;
      } else {
        final insertedId = await _dbHelper.insert(model);
        _editingItem = model.copyWith(id: insertedId);
        _lastSavedKey = key;
      }
      await loadRecentSaved();
      _showFeedback("Bill Saved ✓");
      return true;
    } catch (e) {
      debugPrint("Error saving bill: $e");
      _showFeedback("Failed to save bill");
      return false;
    }
  }

  /// Hides the floating payment-type selector when clicking outside.
  void dismissPaymentTypeSelector() {
    if (!_showPaymentTypeSelector) return;
    _showPaymentTypeSelector = false;
    notifyListeners();
  }

  /// Adds current result to running session memory (M+).
  /// Displays the updated memory total immediately and marks as evaluated
  /// (like '=') so the next digit starts a fresh number.
  void memoryAdd() => _applyMemoryDelta(isAdd: true);

  /// Subtracts current result from running session memory (M-).
  /// Displays the updated memory total immediately and marks as evaluated
  /// (like '=') so the next digit starts a fresh number.
  void memorySubtract() => _applyMemoryDelta(isAdd: false);

  void _applyMemoryDelta({required bool isAdd}) {
    final double? currentVal = _extractCurrentNumericValue();
    if (currentVal == null || currentVal == 0.0) {
      if (hasMemory) {
        memoryRecall();
        _hasEvaluated = true;
        _showFeedback("M: ${FormatNumber.format(_memory)}");
      } else {
        showWarning("Enter a number first");
      }
      return;
    }
    final signedVal = isAdd ? currentVal : -currentVal;
    _memory += signedVal;
    _recordMemoryTerm(signedVal);
    _expression = "";
    _result = FormatNumber.format(_memory);
    _hasEvaluated = true;
    _cursorOffset = null;
    _lastSavedKey = null;
    _editingItem = null;
    final signChar = isAdd ? '+' : '-';
    _showFeedback("M: ${FormatNumber.format(_memory)} ($signChar${FormatNumber.format(currentVal)})");
  }

  void _recordMemoryTerm(double signedVal) {
    final absStr = FormatNumber.format(signedVal.abs()).replaceAll(',', '');
    if (_memoryTerms.isEmpty) {
      _memoryTerms.add(signedVal < 0 ? '-$absStr' : absStr);
    } else {
      _memoryTerms.add(signedVal < 0 ? '-$absStr' : '+$absStr');
    }
  }

  /// Loads every M+ / M- number as an editable expression on screen (double-tap M:).
  void recallMemoryExpression() {
    if (_memoryTerms.isEmpty && !hasMemory) return;

    var expr = _memoryTerms.isNotEmpty
        ? _memoryTerms.join('')
        : FormatNumber.format(_memory).replaceAll(',', '');
    if (expr.startsWith('+')) {
      expr = expr.substring(1);
    }

    _expression = expr;
    _hasEvaluated = false;
    _isEditingMemory = true;
    _cursorOffset = expr.length;
    _lastSavedKey = null;
    _editingItem = null;
    _updateLiveResult();
    _showFeedback("Edit M+ Expression");
  }

  /// Recalls the current memory value into the calculation (MR).
  void memoryRecall() {
    if (!hasMemory) return;

    final memStr = FormatNumber.format(_memory).replaceAll(',', '');
    if (_hasEvaluated || _expression.isEmpty) {
      _expression = memStr;
      _hasEvaluated = false;
      _lastSavedKey = null;
    } else if (_isLastCharOperator()) {
      _expression += memStr;
    } else {
      // Replace current number token with memory
      final token = _getCurrentNumberToken();
      _expression = _expression.substring(0, _expression.length - token.length) + memStr;
    }

    _updateLiveResult();
    notifyListeners();
  }

  /// Clears the memory accumulator to 0 (MC).
  void memoryClear() {
    _memory = 0.0;
    _memoryTerms.clear();
    _isEditingMemory = false;
    _showFeedback("Memory Cleared");
  }

  /// Restores a previously saved calculation into the active calculator for editing.
  void restoreSaved(HistoryModel item) {
    final normalizedType = PaymentType.normalize(item.paymentType);
    _expression = item.expression;
    _result = item.result;
    _paidInput = item.paidMinor != null
        ? FormatNumber.fromMinorUnits(item.paidMinor!).replaceAll(',', '')
        : "";
    _isPaidFocused = false;
    _hasEvaluated = true;
    _showPaymentTypeSelector = false;
    _selectedPaymentType = normalizedType;
    _isEditingMemory = false;
    _cursorOffset = null;
    _editingItem = item;
    _lastSavedKey = _buildBillKey(
      item.expression,
      item.result,
      item.paidMinor,
      item.changeMinor,
      normalizedType,
    );
    notifyListeners();
  }

  /// Syncs external updates (e.g. changing payment method in Sale History)
  /// with recent bills and the currently loaded item if active.
  Future<void> syncExternalUpdate(HistoryModel updated) async {
    if (_editingItem != null && _editingItem!.id == updated.id) {
      final normalized = PaymentType.normalize(updated.paymentType);
      _editingItem = updated;
      _selectedPaymentType = normalized;
      _lastSavedKey = _buildBillKey(
        updated.expression,
        updated.result,
        updated.paidMinor,
        updated.changeMinor,
        normalized,
      );
    }
    await loadRecentSaved();
  }

  void _resetBillState({String initialExpression = ""}) {
    _expression = initialExpression;
    _result = "0";
    _paidInput = "";
    _isPaidFocused = false;
    _hasEvaluated = false;
    _showPaymentTypeSelector = false;
    _selectedPaymentType = _lastUsedPaymentType;
    _cursorOffset = null;
    _lastSavedKey = null;
    _editingItem = null;
  }

  void _clearFeedbackState() {
    _feedbackTimer?.cancel();
    _feedbackMessage = null;
    _feedbackIsWarning = false;
  }

  void _updateLiveResult() {
    if (_expression.isEmpty) {
      _result = "0";
      return;
    }
    final live = CalculatorEngine.evaluate(_expression);
    // Don't show error messages on partial input (e.g. when typing "150 +")
    if (live != "Error" && live != "Cannot divide by zero") {
      _result = live;
    }
  }

  double? _extractCurrentNumericValue() {
    final numStr = _result.replaceAll(',', '');
    return double.tryParse(numStr);
  }

  String _getCurrentNumberToken() {
    for (int i = _expression.length - 1; i >= 0; i--) {
      final char = _expression[i];
      if (char == '+' || char == '-' || char == '×' || char == '÷') {
        return _expression.substring(i + 1);
      }
    }
    return _expression;
  }

  String _getTokenAt(int pos) {
    int start = pos;
    while (start > 0) {
      final c = _expression[start - 1];
      if (c == '+' || c == '-' || c == '×' || c == '÷') break;
      start--;
    }
    int end = pos;
    while (end < _expression.length) {
      final c = _expression[end];
      if (c == '+' || c == '-' || c == '×' || c == '÷') break;
      end++;
    }
    return _expression.substring(start, end);
  }

  bool _isLastCharOperator() {
    if (_expression.isEmpty) return false;
    final last = _expression[_expression.length - 1];
    return last == '+' || last == '-' || last == '×' || last == '÷';
  }

  void _showFeedback(String msg, {bool isWarning = false}) {
    _feedbackMessage = msg;
    _feedbackIsWarning = isWarning;
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 2000), () {
      _feedbackMessage = null;
      _feedbackIsWarning = false;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }
}
