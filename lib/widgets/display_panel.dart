import 'dart:ui' show ImageFilter, lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/history_model.dart';
import '../providers/calculator_provider.dart';
import '../utils/constants.dart';
import '../utils/format_number.dart';
import 'saved_results_bar.dart';

/// Dual-line shopkeeper display panel featuring:
/// - Top-left: Live date/time and active Memory indicator pill
/// - Top-right: 3 previous saved results from SQLite (tap to restore)
/// - Bottom: Large expression line and ultra-large, high-contrast result
class DisplayPanel extends StatefulWidget {
  const DisplayPanel({super.key});

  @override
  State<DisplayPanel> createState() => _DisplayPanelState();
}

class _DisplayPanelState extends State<DisplayPanel> {
  final TextEditingController _expressionController = TextEditingController();
  final TextEditingController _resultController = TextEditingController();
  final TextEditingController _paidController = TextEditingController();
  final ScrollController _expressionScrollController = ScrollController();
  final FocusNode _expressionFocusNode = FocusNode();
  final FocusNode _resultFocusNode = FocusNode();
  final FocusNode _paidFocusNode = FocusNode();
  bool _shouldAutoScrollExpression = true;
  bool _expressionScrollScheduled = false;

  @override
  void dispose() {
    _expressionController.dispose();
    _resultController.dispose();
    _paidController.dispose();
    _expressionScrollController.dispose();
    _expressionFocusNode.dispose();
    _resultFocusNode.dispose();
    _paidFocusNode.dispose();
    super.dispose();
  }

  void _scheduleScrollExpressionToEnd() {
    if (_expressionScrollScheduled) return;
    _expressionScrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _expressionScrollScheduled = false;
      if (!mounted || !_shouldAutoScrollExpression) return;
      if (_expressionScrollController.hasClients) {
        final maxExtent = _expressionScrollController.position.maxScrollExtent;
        if (_expressionScrollController.offset != maxExtent) {
          _expressionScrollController.jumpTo(maxExtent);
        }
      }
    });
  }

  void _syncControllers(CalculatorProvider calcProvider) {
    if (_expressionController.text != calcProvider.expression) {
      final targetOffset = (calcProvider.cursorOffset ?? calcProvider.expression.length)
          .clamp(0, calcProvider.expression.length);
      _expressionController.value = TextEditingValue(
        text: calcProvider.expression,
        selection: TextSelection.collapsed(offset: targetOffset),
      );
      _shouldAutoScrollExpression = targetOffset == calcProvider.expression.length;
      if (_shouldAutoScrollExpression) {
        _scheduleScrollExpressionToEnd();
      }
    }

    if (_resultController.text != calcProvider.result && !_resultFocusNode.hasFocus) {
      _resultController.value = TextEditingValue(
        text: calcProvider.result,
        selection: TextSelection.collapsed(offset: calcProvider.result.length),
      );
    } else if (_resultController.text != calcProvider.result && _resultFocusNode.hasFocus) {
      final offset = _resultController.selection.baseOffset.clamp(0, calcProvider.result.length);
      _resultController.value = TextEditingValue(
        text: calcProvider.result,
        selection: TextSelection.collapsed(offset: offset),
      );
    }

    if (_paidController.text != calcProvider.paidInput) {
      final offset = _paidFocusNode.hasFocus
          ? _paidController.selection.baseOffset.clamp(0, calcProvider.paidInput.length)
          : calcProvider.paidInput.length;
      _paidController.value = TextEditingValue(
        text: calcProvider.paidInput,
        selection: TextSelection.collapsed(offset: offset),
      );
    }
  }

  void _syncExpressionCursor(CalculatorProvider calcProvider, int length) {
    final offset = _expressionController.selection.baseOffset;
    calcProvider.setCursorOffset(offset);
    _shouldAutoScrollExpression = offset >= length;
    if (_shouldAutoScrollExpression) {
      _scheduleScrollExpressionToEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final calcProvider = context.watch<CalculatorProvider>();
    _syncControllers(calcProvider);

    final formattedDate = DateFormat('d MMM yyyy, h:mm a').format(DateTime.now());
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompact = screenHeight < 660;
    final panelPadding = isCompact ? 12.0 : 16.0;
    final isExpressionActive = calcProvider.expression.isNotEmpty && !calcProvider.hasEvaluated;
    final bigFontSize = isCompact ? 36.0 : 44.0;
    final smallFontSize = isCompact ? 19.0 : 22.0;
    final isError = calcProvider.result == "Cannot divide by zero" || calcProvider.result == "Error";

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedHeight = constraints.hasBoundedHeight;
        final contentColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment:
              hasBoundedHeight ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
          children: [
            _buildTopHeaderRow(calcProvider, formattedDate),
            SizedBox(height: isCompact ? 8 : 12),
            _buildExpressionAndResult(
              calcProvider: calcProvider,
              isCompact: isCompact,
              isExpressionActive: isExpressionActive,
              bigFontSize: bigFontSize,
              smallFontSize: smallFontSize,
              isError: isError,
            ),
          ],
        );

        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: double.infinity,
              height: hasBoundedHeight ? constraints.maxHeight : null,
              padding: EdgeInsets.all(panelPadding),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1D202A), Color(0xFF12141A)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: calcProvider.hasMemory
                      ? AppColors.brand.withAlpha(75)
                      : AppColors.highlightBorder,
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: hasBoundedHeight
                  ? LayoutBuilder(
                      builder: (context, inner) => SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: inner.maxHeight),
                          child: contentColumn,
                        ),
                      ),
                    )
                  : contentColumn,
            ),
            _buildPaymentSelectorOverlay(calcProvider, isCompact),
            _buildFeedbackOverlay(calcProvider),
          ],
        );
      },
    );
  }

  Widget _buildTopHeaderRow(CalculatorProvider calcProvider, String formattedDate) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formattedDate,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () {
                  if (calcProvider.hasMemory) {
                    calcProvider.memoryRecall();
                  }
                },
                onDoubleTap: () {
                  if (calcProvider.hasMemory || calcProvider.hasMemoryTerms) {
                    calcProvider.recallMemoryExpression();
                  }
                },
                onLongPress: () {
                  if (calcProvider.hasMemory || calcProvider.hasMemoryTerms) {
                    calcProvider.memoryClear();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: calcProvider.hasMemory ? AppColors.memoryPill : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: calcProvider.hasMemory
                          ? AppColors.memoryKeyText.withAlpha(100)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.memory,
                        size: 13,
                        color: calcProvider.hasMemory
                            ? AppColors.memoryPillText
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "M: ${calcProvider.memory.toStringAsFixed(calcProvider.memory.truncateToDouble() == calcProvider.memory ? 0 : 2)}",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: calcProvider.hasMemory
                              ? AppColors.memoryPillText
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SavedResultsBar(
            recentSaved: calcProvider.recentSaved,
            onRestore: (item) => calcProvider.restoreSaved(item),
          ),
        ),
      ],
    );
  }

  Widget _buildExpressionAndResult({
    required CalculatorProvider calcProvider,
    required bool isCompact,
    required bool isExpressionActive,
    required double bigFontSize,
    required double smallFontSize,
    required bool isError,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isExpressionActive ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      onEnd: () {
        if (_shouldAutoScrollExpression) {
          _scheduleScrollExpressionToEnd();
        }
      },
      builder: (context, t, _) {
        if (_shouldAutoScrollExpression && (t > 0.0 && t < 1.0)) {
          _scheduleScrollExpressionToEnd();
        }
        final exprSize = lerpDouble(smallFontSize, bigFontSize, t)!;
        final exprColor = Color.lerp(AppColors.textExpression, AppColors.textResult, t)!;
        final resSize = lerpDouble(bigFontSize, smallFontSize, t)!;
        final resColor = isError
            ? AppColors.iosRed
            : Color.lerp(AppColors.textResult, AppColors.textExpression, t)!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                if (notification.direction != ScrollDirection.idle) {
                  _shouldAutoScrollExpression = false;
                }
                return false;
              },
              child: TextField(
                controller: _expressionController,
                scrollController: _expressionScrollController,
                focusNode: _expressionFocusNode,
                keyboardType: TextInputType.none,
                inputFormatters: [
                  _CalculatorKeyFormatter(
                    allowedPattern: RegExp(r'[0-9.+\-×÷]'),
                    normalizeOperators: true,
                    onInvalidKey: (badChar) =>
                        calcProvider.showWarning("Invalid key: '$badChar'"),
                  ),
                ],
                textAlign: TextAlign.right,
                cursorColor: AppColors.brand,
                maxLines: 1,
                style: TextStyle(
                  color: exprColor,
                  fontSize: exprSize,
                  fontWeight: t > 0.5 ? FontWeight.w800 : FontWeight.w500,
                  letterSpacing: lerpDouble(0.8, -0.5, t),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: " ",
                ),
                onTap: () {
                  calcProvider.focusExpressionForEdit();
                  _syncExpressionCursor(calcProvider, calcProvider.expression.length);
                },
                onChanged: (value) {
                  _syncExpressionCursor(calcProvider, value.length);
                  calcProvider.updateExpression(value);
                },
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (calcProvider.canShowPaidOption) ...[
                  _buildPaidWidget(calcProvider),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: TextField(
                    controller: _resultController,
                    focusNode: _resultFocusNode,
                    keyboardType: TextInputType.none,
                    inputFormatters: [
                      _CalculatorKeyFormatter(
                        allowedPattern: RegExp(r'[0-9.,\-]'),
                        normalizeOperators: false,
                        onInvalidKey: (badChar) =>
                            calcProvider.showWarning("Invalid key: '$badChar'"),
                      ),
                    ],
                    textAlign: TextAlign.right,
                    cursorColor: AppColors.brand,
                    maxLines: 1,
                    style: TextStyle(
                      color: resColor,
                      fontSize: resSize,
                      fontWeight: t < 0.5 ? FontWeight.w800 : FontWeight.w600,
                      letterSpacing: lerpDouble(-0.5, 0.3, t),
                      fontFeatures: const [FontFeature.tabularFigures()],
                      shadows: t < 0.5
                          ? [
                              Shadow(
                                color: isError
                                    ? AppColors.iosRed.withAlpha(80)
                                    : Colors.white.withAlpha((30 * (1 - t)).round()),
                                blurRadius: 12,
                              ),
                            ]
                          : const [],
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onTap: () => calcProvider.focusResultForEdit(),
                    onChanged: (value) => calcProvider.updateResult(value),
                  ),
                ),
              ],
            ),
            if (calcProvider.changeMinor != null) ...[
              const SizedBox(height: 2),
              _buildChangeDisplay(calcProvider.changeMinor!, isCompact),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPaymentSelectorOverlay(CalculatorProvider calcProvider, bool isCompact) {
    return Positioned(
      top: 6,
      bottom: 6,
      left: 10,
      right: 10,
      child: Align(
        alignment: Alignment.bottomRight,
        child: IgnorePointer(
          ignoring: !calcProvider.showPaymentTypeSelector,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                alignment: Alignment.bottomRight,
                child: child,
              ),
            ),
            child: calcProvider.showPaymentTypeSelector
                ? _buildPaymentTypeSelector(calcProvider, isCompact)
                : const SizedBox.shrink(key: ValueKey('no_payment_selector')),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackOverlay(CalculatorProvider calcProvider) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: anim, child: child),
            ),
            child: calcProvider.feedbackMessage != null
                ? Container(
                    key: ValueKey('${calcProvider.feedbackIsWarning}:${calcProvider.feedbackMessage}'),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: calcProvider.feedbackIsWarning
                          ? AppColors.iosRed
                          : AppColors.saveKey,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (calcProvider.feedbackIsWarning) ...[
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            calcProvider.feedbackMessage!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('no_feedback')),
          ),
        ),
      ),
    );
  }

  Widget _buildPaidWidget(CalculatorProvider calcProvider) {
    final showField = calcProvider.isPaidFocused || calcProvider.paidInput.isNotEmpty;

    if (!showField) {
      return Material(
        color: AppColors.memoryKey,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => calcProvider.focusPaidInput(),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.brand.withAlpha(110)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.payments_outlined, color: AppColors.brand, size: 15),
                SizedBox(width: 5),
                Text(
                  'Paid',
                  style: TextStyle(
                    color: AppColors.brand,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => calcProvider.focusPaidInput(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 135,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: calcProvider.isPaidFocused ? AppColors.brand : AppColors.border,
            width: calcProvider.isPaidFocused ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            const Text(
              'Paid ',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Expanded(
              child: TextField(
                controller: _paidController,
                focusNode: _paidFocusNode,
                keyboardType: TextInputType.none,
                inputFormatters: [
                  _CalculatorKeyFormatter(
                    allowedPattern: RegExp(r'[0-9.,]'),
                    normalizeOperators: false,
                    onInvalidKey: (badChar) =>
                        calcProvider.showWarning("Invalid key: '$badChar'"),
                  ),
                ],
                textAlign: TextAlign.right,
                cursorColor: AppColors.brand,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  hintText: '0',
                  hintStyle: TextStyle(color: AppColors.textMuted),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onTap: () => calcProvider.focusPaidInput(),
                onChanged: calcProvider.updatePaidInput,
              ),
            ),
            if (calcProvider.paidInput.isNotEmpty) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => calcProvider.clearPaidInput(),
                child: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 15),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChangeDisplay(int changeMinor, bool isCompact) {
    final isShort = changeMinor < 0;
    final formatted = FormatNumber.fromMinorUnits(isShort ? -changeMinor : changeMinor);
    final label = isShort ? 'Short: $formatted' : 'Change: $formatted';
    final color = isShort ? AppColors.iosRed : AppColors.saveKey;

    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: isCompact ? 18 : 22,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentTypeSelector(CalculatorProvider calcProvider, bool isCompact) {
    final selected = calcProvider.selectedPaymentType;
    final activeColor = PaymentType.color(selected);

    return TapRegion(
      onTapOutside: (_) => calcProvider.dismissPaymentTypeSelector(),
      child: ConstrainedBox(
        key: const Key('payment_type_selector'),
        constraints: const BoxConstraints(maxWidth: 196),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(170),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: activeColor.withAlpha(28),
                blurRadius: 14,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: EdgeInsets.all(isCompact ? 7 : 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xF0252936), Color(0xF0151821)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withAlpha(34),
                      width: 1.0,
                    ),
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              calcProvider.isEditing
                                  ? Icons.receipt_long_rounded
                                  : Icons.payments_outlined,
                              size: 13,
                              color: activeColor,
                            ),
                            const SizedBox(width: 5),
                            const Expanded(
                              child: Text(
                                'Select Payment',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textExpression,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: isCompact ? 5 : 6),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withAlpha(220),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0; i < PaymentType.all.length; i++) ...[
                                if (i > 0) SizedBox(height: isCompact ? 3 : 4),
                                _buildVerticalPaymentOption(
                                  calcProvider: calcProvider,
                                  type: PaymentType.all[i],
                                  isSelected: selected == PaymentType.all[i],
                                  isCompact: isCompact,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalPaymentOption({
    required CalculatorProvider calcProvider,
    required String type,
    required bool isSelected,
    required bool isCompact,
  }) {
    final color = PaymentType.color(type);
    final label = PaymentType.label(type);
    final icon = PaymentType.icon(type);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => calcProvider.selectPaymentType(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: isCompact ? 7 : 9,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    color.withAlpha(64),
                    color.withAlpha(32),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isSelected ? color.withAlpha(190) : Colors.transparent,
            width: 1.1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: isCompact ? 15 : 17,
              color: isSelected ? color : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textExpression,
                  fontSize: isCompact ? 12.5 : 13.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_rounded,
                size: 15,
                color: color,
              ),
          ],
        ),
      ),
    );
  }
}

/// Filters invalid keyboard/pasted characters and fires [onInvalidKey] warning.
class _CalculatorKeyFormatter extends TextInputFormatter {
  final RegExp allowedPattern;
  final bool normalizeOperators;
  final ValueChanged<String> onInvalidKey;

  const _CalculatorKeyFormatter({
    required this.allowedPattern,
    required this.normalizeOperators,
    required this.onInvalidKey,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = normalizeOperators
        ? newValue.text.replaceAll('*', '×').replaceAll('/', '÷')
        : newValue.text;

    final buffer = StringBuffer();
    String? invalidChar;
    for (int i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (allowedPattern.hasMatch(ch)) {
        buffer.write(ch);
      } else {
        invalidChar ??= ch;
      }
    }

    if (invalidChar != null) {
      onInvalidKey(invalidChar);
      return oldValue;
    }

    if (normalized == newValue.text) {
      return newValue;
    }

    final offset = newValue.selection.baseOffset.clamp(0, buffer.length);
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
