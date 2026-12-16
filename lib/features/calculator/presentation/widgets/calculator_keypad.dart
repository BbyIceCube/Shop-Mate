import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/calculator_button.dart';

/// Shared 6-row shopkeeper/standard calculator keypad grid with uniform borders
/// and hold-to-repeat `DEL`.
class CalculatorKeypad extends StatelessWidget {
  final Key delButtonKey;
  final double delFontSize;
  final double cFontSize;
  final double mulDivFontSize;
  final double minusFontSize;
  final double plusFontSize;
  final VoidCallback onMemoryAdd;
  final VoidCallback onMemorySubtract;
  final VoidCallback onPercentage;
  final VoidCallback onDelete;
  final VoidCallback onAllClear;
  final VoidCallback onClear;
  final ValueChanged<String> onOperator;
  final ValueChanged<String> onDigit;
  final VoidCallback onDecimal;
  final VoidCallback onEvaluate;

  const CalculatorKeypad({
    super.key,
    required this.delButtonKey,
    this.delFontSize = 22,
    this.cFontSize = 22,
    this.mulDivFontSize = 26,
    this.minusFontSize = 28,
    this.plusFontSize = 26,
    required this.onMemoryAdd,
    required this.onMemorySubtract,
    required this.onPercentage,
    required this.onDelete,
    required this.onAllClear,
    required this.onClear,
    required this.onOperator,
    required this.onDigit,
    required this.onDecimal,
    required this.onEvaluate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Row 1: M+, M-, %, DEL
        Expanded(
          flex: 1,
          child: Row(
            children: [
              CalculatorButton(
                label: "M+",
                backgroundColor: AppColors.memoryKey,
                textColor: AppColors.memoryKeyText,
                onTap: onMemoryAdd,
              ),
              CalculatorButton(
                label: "M-",
                backgroundColor: AppColors.memoryKey,
                textColor: AppColors.memoryKeyText,
                onTap: onMemorySubtract,
              ),
              CalculatorButton(
                label: "%",
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: 22,
                onTap: onPercentage,
              ),
              CalculatorButton(
                key: delButtonKey,
                label: "DEL",
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: delFontSize,
                repeatOnHold: true,
                onTap: onDelete,
              ),
            ],
          ),
        ),

        // Row 2: AC, C, ÷, ×
        Expanded(
          flex: 1,
          child: Row(
            children: [
              CalculatorButton(
                label: "AC",
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.iosRed,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                onTap: onAllClear,
              ),
              CalculatorButton(
                label: "C",
                backgroundColor: AppColors.actionKey,
                textColor: AppColors.actionKeyText,
                fontSize: cFontSize,
                onTap: onClear,
              ),
              CalculatorButton(
                label: "÷",
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: mulDivFontSize,
                onTap: () => onOperator("÷"),
              ),
              CalculatorButton(
                label: "×",
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: mulDivFontSize,
                onTap: () => onOperator("×"),
              ),
            ],
          ),
        ),

        // Row 3: 7, 8, 9, -
        Expanded(
          flex: 1,
          child: Row(
            children: [
              CalculatorButton(
                label: "7",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("7"),
              ),
              CalculatorButton(
                label: "8",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("8"),
              ),
              CalculatorButton(
                label: "9",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("9"),
              ),
              CalculatorButton(
                label: "-",
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: minusFontSize,
                onTap: () => onOperator("-"),
              ),
            ],
          ),
        ),

        // Row 4: 4, 5, 6, +
        Expanded(
          flex: 1,
          child: Row(
            children: [
              CalculatorButton(
                label: "4",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("4"),
              ),
              CalculatorButton(
                label: "5",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("5"),
              ),
              CalculatorButton(
                label: "6",
                backgroundColor: AppColors.numKey,
                textColor: AppColors.numKeyText,
                onTap: () => onDigit("6"),
              ),
              CalculatorButton(
                label: "+",
                backgroundColor: AppColors.opKey,
                textColor: AppColors.opKeyText,
                fontSize: plusFontSize,
                onTap: () => onOperator("+"),
              ),
            ],
          ),
        ),

        // Lower Keypad Block (Rows 5-6: Digits 1-3, 00-0-. on left; 2-row tall '=' on right)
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
                            label: "1",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => onDigit("1"),
                          ),
                          CalculatorButton(
                            label: "2",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => onDigit("2"),
                          ),
                          CalculatorButton(
                            label: "3",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => onDigit("3"),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          CalculatorButton(
                            label: "00",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => onDigit("00"),
                          ),
                          CalculatorButton(
                            label: "0",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            onTap: () => onDigit("0"),
                          ),
                          CalculatorButton(
                            label: ".",
                            backgroundColor: AppColors.numKey,
                            textColor: AppColors.numKeyText,
                            fontSize: 26,
                            onTap: onDecimal,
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
                      label: "=",
                      backgroundColor: AppColors.equalsKey,
                      textColor: AppColors.equalsKeyText,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      onTap: onEvaluate,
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
