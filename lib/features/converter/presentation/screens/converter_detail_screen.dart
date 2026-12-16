import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../domain/unit_definitions.dart';
import '../../domain/unit_model.dart';
import '../providers/unit_converter_provider.dart';
import '../widgets/conversion_cards.dart';
import '../widgets/currency_gate_overlay.dart';
import '../widgets/currency_status_bar.dart';
import '../widgets/unit_picker_sheet.dart';
import 'custom_units_screen.dart';

/// Detail conversion screen with instant From/To conversion, swap, copy,
/// all-unit results breakdown, currency status/refresh, and favorite toggle.
class ConverterDetailScreen extends StatefulWidget {
  const ConverterDetailScreen({super.key});

  @override
  State<ConverterDetailScreen> createState() => _ConverterDetailScreenState();
}

class _ConverterDetailScreenState extends State<ConverterDetailScreen> {
  late final TextEditingController _inputController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<UnitConverterProvider>();
    _inputController = TextEditingController(text: provider.inputText);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _syncController(String text) {
    if (_inputController.text != text) {
      _inputController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  void _copyText(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $label: $text'),
        backgroundColor: AppColors.card,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final provider = context.watch<UnitConverterProvider>();
    _syncController(provider.inputText);

    final category = UnitDefinitions.getCategory(provider.selectedCategory);
    final units = provider.currentUnits;
    final fromUnit = provider.fromUnit;
    final toUnit = provider.toUnit;
    final allResults = provider.allUnitResults;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Row(
          children: [
            Icon(category.icon, color: AppColors.brand, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AppStrings.categoryName(category.id, category.name),
                style: TextStyle(
                  color: AppColors.textResult,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              provider.isCurrentFavorite ? Icons.star : Icons.star_border,
              color: provider.isCurrentFavorite ? AppColors.brand : AppColors.textExpression,
            ),
            tooltip: 'Favorite Pair',
            onPressed: () => provider.toggleFavorite(),
          ),
          if (category.id != UnitCategoryId.currency &&
              category.id != UnitCategoryId.temperature &&
              category.id != UnitCategoryId.fuelEconomy)
            IconButton(
              icon: Icon(Icons.tune, color: AppColors.textResult),
              tooltip: 'Custom Units & Packaging',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomUnitsScreen(
                      initialTab: category.id == UnitCategoryId.packaging ? 0 : 1,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: CurrencyGateOverlay(
        isCurrency: category.id == UnitCategoryId.currency,
        provider: provider,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (category.id == UnitCategoryId.currency)
                  CurrencyStatusBar(provider: provider),
                ConversionInputCard(
                  controller: _inputController,
                  provider: provider,
                  fromUnit: fromUnit,
                  onPickUnit: () => showUnitPickerSheet(
                    context: context,
                    units: units,
                    selectedId: fromUnit.id,
                    onSelected: provider.setFromUnit,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: Material(
                      color: AppColors.card,
                      shape: CircleBorder(side: BorderSide(color: AppColors.border)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => provider.swapUnits(),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Icon(Icons.swap_vert, color: AppColors.brand, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),
                ConversionOutputCard(
                  provider: provider,
                  toUnit: toUnit,
                  onPickUnit: () => showUnitPickerSheet(
                    context: context,
                    units: units,
                    selectedId: toUnit.id,
                    onSelected: provider.setToUnit,
                  ),
                  onCopyResult: (text) => _copyText(context, text, toUnit.symbol),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Units',
                        style: TextStyle(
                          color: AppColors.textExpression,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${allResults.length}',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: List.generate(allResults.length, (idx) {
                      final row = allResults[idx];
                      final isTarget = row.unit.id == toUnit.id;
                      return Column(
                        children: [
                          if (idx > 0) Divider(height: 1, color: AppColors.border),
                          ListTile(
                            dense: true,
                            tileColor: isTarget ? AppColors.brand.withAlpha(14) : null,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                            onTap: () => provider.setToUnit(row.unit.id),
                            title: Row(
                              children: [
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    row.unit.symbol,
                                    style: TextStyle(
                                      color: isTarget ? AppColors.brand : AppColors.textExpression,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppStrings.unitName(row.unit),
                                    style: TextStyle(
                                      color: AppColors.textResult,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  row.formattedValue,
                                  style: TextStyle(
                                    color: isTarget ? AppColors.brand : AppColors.textResult,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: Icon(Icons.copy, size: 16, color: AppColors.textMuted),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Copy value',
                                  onPressed: () =>
                                      _copyText(context, row.formattedValue, row.unit.symbol),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
