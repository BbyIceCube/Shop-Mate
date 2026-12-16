import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/expression_wrapper.dart';
import '../../../../core/utils/format_number.dart';
import '../../../../core/widgets/saved_results_bar.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../../settings/presentation/providers/theme_provider.dart';
import '../providers/calculator_provider.dart';
import 'calculator_feedback_overlay.dart';
import 'paid_input_chip.dart';

/// Dual-line shopkeeper display panel featuring date/time, M+ pill,
/// recent saved results tape, active expression/total, and Paid/Change hook.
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
  bool _isInspectingOverflow = false;
  bool _wasEvaluated = false;

  @override
  void initState() {
    super.initState();
    _expressionFocusNode.addListener(_handleExpressionFocusChange);
  }

  void _handleExpressionFocusChange() {
    if (!_expressionFocusNode.hasFocus && _isInspectingOverflow && mounted) {
      setState(() => _isInspectingOverflow = false);
    }
  }

  @override
  void dispose() {
    _expressionFocusNode.removeListener(_handleExpressionFocusChange);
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
    context.watch<ThemeProvider>();
    context.watch<LanguageProvider>();
    _syncControllers(calcProvider);

    final formattedDate = DateFormat('d MMM yyyy, h:mm a').format(DateTime.now());
    final screenHeight = MediaQuery.sizeOf(context).height;
    final baseCompact = screenHeight < 660;
    final isExpressionActive = calcProvider.expression.isNotEmpty && !calcProvider.hasEvaluated;
    final isError = calcProvider.result == "Cannot divide by zero" || calcProvider.result == "Error";

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedHeight = constraints.hasBoundedHeight;
        final isCompact = baseCompact || (hasBoundedHeight && constraints.maxHeight < 250);
        final horizontalPadding = isCompact ? 10.0 : 12.0;
        final verticalPadding = isCompact ? 14.0 : 18.0;
        final exprBigFontSize = isCompact ? 26.0 : 30.0;
        final resBigFontSize = isCompact ? 32.0 : 38.0;
        final smallFontSize = isCompact ? 17.5 : 19.5;

        final expressionSection = _buildExpressionAndResult(
          calcProvider: calcProvider,
          isCompact: isCompact,
          isExpressionActive: isExpressionActive,
          exprBigFontSize: exprBigFontSize,
          resBigFontSize: resBigFontSize,
          smallFontSize: smallFontSize,
          isError: isError,
        );
        final sectionDivider = Container(
          margin: EdgeInsets.symmetric(vertical: isCompact ? 5 : 7),
          height: 1,
          color: AppColors.border,
        );

        final contentColumn = hasBoundedHeight
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildTopHeaderRow(
                      calcProvider,
                      formattedDate,
                      fillAvailableHeight: true,
                    ),
                  ),
                  sectionDivider,
                  expressionSection,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTopHeaderRow(calcProvider, formattedDate),
                  sectionDivider,
                  expressionSection,
                ],
              );

        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: double.infinity,
              height: hasBoundedHeight ? constraints.maxHeight : null,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.border,
                  width: 1.0,
                ),
              ),
              child: contentColumn,
            ),
            CalculatorFeedbackOverlay(
              message: calcProvider.feedbackMessage,
              isWarning: calcProvider.feedbackIsWarning,
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopHeaderRow(
    CalculatorProvider calcProvider,
    String formattedDate, {
    bool fillAvailableHeight = false,
  }) {
    if (calcProvider.hasEvaluated && !_wasEvaluated) {
      _isInspectingOverflow = false;
    }
    _wasEvaluated = calcProvider.hasEvaluated;
    return Row(
      crossAxisAlignment:
          fillAvailableHeight ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 4,
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formattedDate,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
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
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: calcProvider.hasMemory
                            ? AppColors.memoryKeyText.withAlpha(110)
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
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: SavedResultsBar(
            recentSaved: calcProvider.recentSaved,
            onRestore: (item) => calcProvider.restoreSaved(item),
            fillAvailableHeight: fillAvailableHeight,
          ),
        ),
      ],
    );
  }

  Widget _buildExpressionAndResult({
    required CalculatorProvider calcProvider,
    required bool isCompact,
    required bool isExpressionActive,
    required double exprBigFontSize,
    required double resBigFontSize,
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
        final exprColor = Color.lerp(AppColors.textExpression, AppColors.textResult, t)!;
        final exprSize = lerpDouble(smallFontSize, exprBigFontSize, t)!;
        final exprStyle = TextStyle(
          color: exprColor,
          fontSize: exprSize,
          height: 1.08,
          fontWeight: t > 0.5 ? FontWeight.w800 : FontWeight.w500,
          letterSpacing: lerpDouble(0.6, -0.4, t),
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        final exprStrut = StrutStyle(
          fontSize: exprSize,
          height: 1.08,
          forceStrutHeight: true,
        );
        final resSize = lerpDouble(resBigFontSize, smallFontSize, t)!;
        final resColor = isError
            ? AppColors.iosRed
            : Color.lerp(AppColors.textResult, AppColors.textExpression, t)!;

        final cursorOffset = calcProvider.cursorOffset;
        final isEditingMiddle = _expressionFocusNode.hasFocus &&
            cursorOffset != null &&
            cursorOffset < calcProvider.expression.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, exprConstraints) {
                final textScaler = MediaQuery.textScalerOf(context);
                final showFormattedExpression =
                    calcProvider.expression.isNotEmpty &&
                    !_isInspectingOverflow &&
                    !isEditingMiddle;

                final exprField = NotificationListener<UserScrollNotification>(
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
                        allowedPattern: RegExp(r'[0-9.+\-×÷%]'),
                        normalizeOperators: true,
                        onInvalidKey: (badChar) =>
                            calcProvider.showWarning("Invalid key: '$badChar'"),
                      ),
                    ],
                    textAlign: TextAlign.right,
                    cursorColor: AppColors.brand,
                    minLines: 1,
                    maxLines: 3,
                    strutStyle: exprStrut,
                    style: exprStyle,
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
                );

                if (!showFormattedExpression) {
                  return exprField;
                }

                final displayText = wrapExpressionForDisplay(
                  expr: calcProvider.expression,
                  style: exprStyle,
                  strutStyle: exprStrut,
                  maxWidth: exprConstraints.maxWidth,
                  textScaler: textScaler,
                );

                return Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() => _isInspectingOverflow = true);
                        calcProvider.focusExpressionForEdit();
                        _expressionFocusNode.requestFocus();
                      },
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          displayText,
                          textAlign: TextAlign.right,
                          maxLines: 3,
                          strutStyle: exprStrut,
                          style: exprStyle,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.0,
                        child: IgnorePointer(child: exprField),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (calcProvider.canShowPaidOption) ...[
                  PaidInputChip(
                    calcProvider: calcProvider,
                    controller: _paidController,
                    focusNode: _paidFocusNode,
                    inputFormatter: _CalculatorKeyFormatter(
                      allowedPattern: RegExp(r'[0-9.,]'),
                      normalizeOperators: false,
                      onInvalidKey: (badChar) =>
                          calcProvider.showWarning("Invalid key: '$badChar'"),
                    ),
                  ),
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
                    strutStyle: StrutStyle(
                      fontSize: resSize,
                      height: 1.08,
                      forceStrutHeight: true,
                    ),
                    style: TextStyle(
                      color: resColor,
                      fontSize: resSize,
                      height: 1.08,
                      fontWeight: t < 0.5 ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: lerpDouble(-0.5, 0.3, t),
                      fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildChangeDisplay(int changeMinor, bool isCompact) {
    final isShort = changeMinor < 0;
    final formatted = FormatNumber.fromMinorUnits(isShort ? -changeMinor : changeMinor);
    final label = isShort ? 'Short: $formatted' : 'Change: $formatted';
    final color = isShort ? AppColors.iosRed : AppColors.saveKey;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 9 : 11,
          vertical: isCompact ? 3 : 4,
        ),
        decoration: BoxDecoration(
          color: color.withAlpha(AppColors.isLightMode ? 18 : 26),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(90), width: 1),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: isCompact ? 16.5 : 19,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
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
