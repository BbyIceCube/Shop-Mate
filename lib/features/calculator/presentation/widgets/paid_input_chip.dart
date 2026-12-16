import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/calculator_provider.dart';

/// Compact Paid cash-received pill and inline field beside the evaluated bill total.
class PaidInputChip extends StatelessWidget {
  final CalculatorProvider calcProvider;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputFormatter inputFormatter;

  const PaidInputChip({
    super.key,
    required this.calcProvider,
    required this.controller,
    required this.focusNode,
    required this.inputFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final showField = calcProvider.isPaidFocused || calcProvider.paidInput.isNotEmpty;

    if (!showField) {
      return Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => calcProvider.focusPaidInput(),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.brand.withAlpha(110)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.payments_outlined, color: AppColors.brand, size: 15),
                const SizedBox(width: 5),
                Text(
                  AppStrings.paid,
                  style: TextStyle(
                    color: AppColors.brand,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: calcProvider.isPaidFocused ? AppColors.brand : AppColors.border,
            width: calcProvider.isPaidFocused ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Text(
              '${AppStrings.paid} ',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                keyboardType: TextInputType.none,
                inputFormatters: [inputFormatter],
                textAlign: TextAlign.right,
                cursorColor: AppColors.brand,
                maxLines: 1,
                style: TextStyle(
                  color: AppColors.textResult,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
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
                child: Icon(Icons.close, color: AppColors.textMuted, size: 15),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
