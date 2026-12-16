import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/expression_wrapper.dart';
import '../../../../core/widgets/saved_results_bar.dart';
import '../providers/standard_calculator_provider.dart';
import 'calculator_feedback_overlay.dart';

/// Display panel for the standalone Calculator mode showing M+ badge,
/// saved results tape, wrapping expression, and result without billing fields.
class StandardDisplayPanel extends StatelessWidget {
  final StandardCalculatorProvider calc;

  const StandardDisplayPanel({super.key, required this.calc});

  @override
  Widget build(BuildContext context) {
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
        final resBigFontSize = isCompact ? 32.0 : 38.0;
        final smallFontSize = isCompact ? 17.5 : 19.5;
        final sectionDivider = Container(
          margin: EdgeInsets.symmetric(vertical: isCompact ? 5 : 7),
          height: 1,
          color: AppColors.border,
        );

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
            final resColor = calc.hasResultError
                ? AppColors.iosRed
                : Color.lerp(AppColors.textResult, AppColors.textExpression, t)!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, exprConstraints) {
                    if (calc.expression.isEmpty) {
                      return Text(
                        ' ',
                        textAlign: TextAlign.right,
                        strutStyle: exprStrut,
                        style: exprStyle,
                      );
                    }
                    final wrapped = wrapExpressionForDisplay(
                      expr: calc.expression,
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
                        sectionDivider,
                        exprAndResult,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        topRow,
                        sectionDivider,
                        exprAndResult,
                      ],
                    ),
            ),
            CalculatorFeedbackOverlay(
              message: calc.feedbackMessage,
              isWarning: calc.feedbackIsWarning,
              animated: false,
            ),
          ],
        );
      },
    );
  }
}
