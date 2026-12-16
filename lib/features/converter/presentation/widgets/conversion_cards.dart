import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/unit_model.dart';
import '../providers/unit_converter_provider.dart';

/// Input ("From") card for the unit/currency converter screen.
class ConversionInputCard extends StatelessWidget {
  final TextEditingController controller;
  final UnitConverterProvider provider;
  final UnitDefinition fromUnit;
  final VoidCallback onPickUnit;

  const ConversionInputCard({
    super.key,
    required this.controller,
    required this.provider,
    required this.fromUnit,
    required this.onPickUnit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'From',
                style: TextStyle(
                  color: AppColors.textExpression,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: _UnitSelectorChip(unit: fromUnit, onTap: onPickUnit),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
                  ],
                  style: TextStyle(
                    color: AppColors.textResult,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: provider.updateInput,
                ),
              ),
              if (provider.inputText.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.clear, color: AppColors.textMuted, size: 22),
                  tooltip: 'Clear input',
                  onPressed: () => provider.clearInput(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Highlighted Output ("To") card displaying the primary converted result,
/// bookmark-save action, and quick copy control.
class ConversionOutputCard extends StatelessWidget {
  final UnitConverterProvider provider;
  final UnitDefinition toUnit;
  final VoidCallback onPickUnit;
  final ValueChanged<String> onCopyResult;

  const ConversionOutputCard({
    super.key,
    required this.provider,
    required this.toUnit,
    required this.onPickUnit,
    required this.onCopyResult,
  });

  @override
  Widget build(BuildContext context) {
    final resultText = provider.formattedResult;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.brand.withAlpha(110), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'To',
                style: TextStyle(
                  color: AppColors.textExpression,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: _UnitSelectorChip(unit: toUnit, onTap: onPickUnit),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    resultText,
                    style: TextStyle(
                      color: AppColors.brand,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.bookmark_add_outlined, color: AppColors.saveKey, size: 22),
                tooltip: 'Save conversion to history',
                onPressed: () async {
                  await provider.saveCurrentToHistory();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Saved to conversion history',
                          style: TextStyle(color: AppColors.textResult),
                        ),
                        backgroundColor: AppColors.card,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
              IconButton(
                icon: Icon(Icons.copy, color: AppColors.textResult, size: 20),
                tooltip: 'Copy result',
                onPressed: () => onCopyResult(resultText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnitSelectorChip extends StatelessWidget {
  final UnitDefinition unit;
  final VoidCallback onTap;

  const _UnitSelectorChip({required this.unit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '${unit.symbol} · ${AppStrings.unitName(unit)}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textResult,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, color: AppColors.brand, size: 18),
          ],
        ),
      ),
    );
  }
}
