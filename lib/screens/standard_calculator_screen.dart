import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/standard_calculator_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import '../utils/expression_wrapper.dart';
import '../widgets/calculator_button.dart';
import '../widgets/saved_results_bar.dart';
import 'standard_history_screen.dart';

/// Standard standalone calculator with memory (M+, M-, M:), Saved Results,
/// and History — without Paid/Change or any shopkeeper sales terminology.
class StandardCalculatorScreen extends StatelessWidget {
  const StandardCalculatorScreen({super.key});

  KeyEventResult _handleKey(
    FocusNode node,
    KeyEvent event,
    StandardCalculatorProvider calc,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      calc.deleteLast();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.escape) {
      calc.allClear();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      calc.evaluate();
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch == null || ch.isEmpty) return KeyEventResult.ignored;
    if (RegExp(r'^[0-9]$').hasMatch(ch)) {
      calc.appendDigit(ch);
      return KeyEventResult.handled;
    }
    if (ch == '.') {
      calc.appendDecimal();
      return KeyEventResult.handled;
    }
    if (ch == '+' || ch == '-') {
      calc.appendOperator(ch);
      return KeyEventResult.handled;
    }
    if (ch == '*' || ch == '×') {
      calc.appendOperator('×');
      return KeyEventResult.handled;
    }
    if (ch == '/' || ch == '÷') {
      calc.appendOperator('÷');
      return KeyEventResult.handled;
    }
    if (ch == '%') {
      calc.appendPercentage();
      return KeyEventResult.handled;
    }
    if (ch == '=') {
      calc.evaluate();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final calc = context.watch<StandardCalculatorProvider>();
    context.watch<ThemeProvider>();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _handleKey(node, event, calc),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppColors.textResult),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Calculator'),
          actions: [
            IconButton(
              key: const Key('standard_history_button'),
              icon: const Icon(Icons.history),
              tooltip: 'History',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StandardHistoryScreen()),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscapeWide =
                  constraints.maxWidth > 700 && constraints.maxHeight < 620;
              final gap = constraints.maxHeight < 660 ? 3.0 : 5.0;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isLandscapeWide ? 960 : 540,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 6.0),
                    child: isLandscapeWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                                  child: SingleChildScrollView(
                                    child: _buildDisplay(context, calc),
                                  ),
                                ),
                              ),
                              SizedBox(width: gap),
                              Expanded(
                                flex: 6,
                                child: _buildKeypad(calc),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Expanded(
                                flex: 9,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                                  child: _buildDisplay(context, calc),
                                ),
                              ),
                              SizedBox(height: gap),
                              Expanded(
                                flex: 11,
                                child: _buildKeypad(calc),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDisplay(BuildContext context, StandardCalculatorProvider calc) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isExpressionActive = calc.expression.isNotEmpty && !calc.hasEvaluated;

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedHeight = constraints.hasBoundedHeight;
        final isCompact =
            screenHeight < 660 || (hasBoundedHeight && constraints.maxHeight < 250);
        final horizontalPadding = isCompact ? 10.0 : 12.0;
        final verticalPadding = isCompact ? 14.0 : 18.0;
        final exprBigFontSize = isCompact ? 26.0 : 30.0;
        final resBigFontSize = isCompact ? 30.0 : 36.0;
        final smallFontSize = isCompact ? 18.0 : 20.0;
        final sectionGap = SizedBox(height: isCompact ? 4 : 6);

        final topRow = Row(
          crossAxisAlignment:
              hasBoundedHeight ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              flex: 4,
              child: Align(
                alignment: Alignment.topLeft,
                child: GestureDetector(
                  onTap: () {
                    if (calc.hasMemory) {
                      calc.memoryRecall();
                    }
                  },
                  onDoubleTap: () {
                    if (calc.hasMemory || calc.hasMemoryTerms) {
                      calc.recallMemoryExpression();
                    }
                  },
                  onLongPress: () {
                    if (calc.hasMemory || calc.hasMemoryTerms) {
                      calc.memoryClear();
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: calc.hasMemory ? AppColors.memoryPill : AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: calc.hasMemory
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
                          color: calc.hasMemory
                              ? AppColors.memoryPillText
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "M: ${calc.memory.toStringAsFixed(calc.memory.truncateToDouble() == calc.memory ? 0 : 2)}",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: calc.hasMemory
                                ? AppColors.memoryPillText
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 6,
              child: SavedResultsBar(
                recentSaved: calc.recentSaved,
                emptyText: 'No saved results yet',
                onRestore: (item) => calc.restoreSaved(item),
                fillAvailableHeight: hasBoundedHeight,
              ),
            ),
          ],
        );

        final exprAndResult = TweenAnimationBuilder<double>(
          tween: Tween<double>(end: isExpressionActive ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final exprColor =
                Color.lerp(AppColors.textExpression, AppColors.textResult, t)!;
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
            final resColor = calc.hasResultError
                ? AppColors.iosRed
                : Color.lerp(AppColors.textResult, AppColors.textExpression, t)!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, exprConstraints) {
                    final wrapped = wrapExpressionForDisplay(
                      expr: calc.expression.isEmpty ? ' ' : calc.expression,
                      style: exprStyle,
                      strutStyle: exprStrut,
                      maxWidth: exprConstraints.maxWidth,
                      textScaler: MediaQuery.textScalerOf(context),
                    );
                    return Text(
                      wrapped,
                      textAlign: TextAlign.right,
                      maxLines: 3,
                      strutStyle: exprStrut,
                      style: exprStyle,
                    );
                  },
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    calc.result,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    style: TextStyle(
                      color: resColor,
                      fontSize: resSize,
                      height: 1.08,
                      fontWeight: t < 0.5 ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: lerpDouble(-0.5, 0.3, t),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            );
          },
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
                border: Border.all(color: AppColors.border, width: 1.0),
              ),
              child: hasBoundedHeight
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: topRow),
                        sectionGap,
                        exprAndResult,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        topRow,
                        sectionGap,
                        exprAndResult,
                      ],
                    ),
            ),
            if (calc.feedbackMessage != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: calc.feedbackIsWarning ? AppColors.iosRed : AppColors.saveKey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        calc.feedbackMessage!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildKeypad(StandardCalculatorProvider calc) {
    return Column(
      children: [
        // Row 1: M+, M-, %, DEL
        Expanded(
          child: Row(
            children: [
              CalculatorButton(
                label: 'M+',
                backgroundColor: AppColors.memoryKey,
                textColor: AppColors.memoryKeyText,
                onTap: calc.memoryAdd,
              ),
              CalculatorButton(
                label: 'M-',
                backgroundColor: AppColors.memoryKey,
                textColor: AppColors.memoryKeyText,
                onTap: calc.memorySubtract,
              ),
              CalculatorButton(
                label: '%',
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: 22,
                onTap: calc.appendPercentage,
              ),
              CalculatorButton(
                key: const Key('std_del_button'),
                label: 'DEL',
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: 18,
                repeatOnHold: true,
                onTap: calc.deleteLast,
              ),
            ],
          ),
        ),
        // Row 2: AC, C, ÷, ×
        Expanded(
          child: Row(
            children: [
              CalculatorButton(
                label: 'AC',
                backgroundColor: AppColors.iosRed,
                textColor: Colors.white,
                fontSize: 20,
                onTap: calc.allClear,
              ),
              CalculatorButton(
                label: 'C',
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: 22,
                onTap: calc.clear,
              ),
              CalculatorButton(
                label: '÷',
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: 28,
                onTap: () => calc.appendOperator('÷'),
              ),
              CalculatorButton(
                label: '×',
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: 28,
                onTap: () => calc.appendOperator('×'),
              ),
            ],
          ),
        ),
        // Row 3: 7, 8, 9, -
        Expanded(
          child: Row(
            children: [
              CalculatorButton(
                label: '7',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('7'),
              ),
              CalculatorButton(
                label: '8',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('8'),
              ),
              CalculatorButton(
                label: '9',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('9'),
              ),
              CalculatorButton(
                label: '-',
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: 32,
                onTap: () => calc.appendOperator('-'),
              ),
            ],
          ),
        ),
        // Row 4: 4, 5, 6, +
        Expanded(
          child: Row(
            children: [
              CalculatorButton(
                label: '4',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('4'),
              ),
              CalculatorButton(
                label: '5',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('5'),
              ),
              CalculatorButton(
                label: '6',
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => calc.appendDigit('6'),
              ),
              CalculatorButton(
                label: '+',
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: 30,
                onTap: () => calc.appendOperator('+'),
              ),
            ],
          ),
        ),
        // Rows 5 & 6: [1 2 3 / 00 0 .] + 2-row '='
        Expanded(
          flex: 2,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CalculatorButton(
                            label: '1',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => calc.appendDigit('1'),
                          ),
                          CalculatorButton(
                            label: '2',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => calc.appendDigit('2'),
                          ),
                          CalculatorButton(
                            label: '3',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => calc.appendDigit('3'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          CalculatorButton(
                            label: '00',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => calc.appendDigit('00'),
                          ),
                          CalculatorButton(
                            label: '0',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => calc.appendDigit('0'),
                          ),
                          CalculatorButton(
                            label: '.',
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            fontSize: 26,
                            onTap: calc.appendDecimal,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    CalculatorButton(
                      label: '=',
                      backgroundColor: AppColors.equalsKey,
                      textColor: AppColors.equalsKeyText,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      onTap: calc.evaluate,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
