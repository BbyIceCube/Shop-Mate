import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/unit_model.dart';
import '../providers/language_provider.dart';
import '../providers/unit_converter_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import '../utils/unit_definitions.dart';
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

  Future<void> _pickUnit({
    required BuildContext context,
    required List<UnitDefinition> units,
    required String selectedId,
    required ValueChanged<String> onSelected,
  }) async {
    String query = '';
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = units.where((u) {
              if (query.isEmpty) return true;
              final q = query.toLowerCase();
              final myName = AppStrings.myanmarUnitNameOrNull(u.id);
              return u.name.toLowerCase().contains(q) ||
                  (myName?.toLowerCase().contains(q) ?? false) ||
                  u.symbol.toLowerCase().contains(q) ||
                  (u.note?.toLowerCase().contains(q) ?? false);
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.65,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: TextField(
                        autofocus: false,
                        style: TextStyle(color: AppColors.textResult),
                        decoration: InputDecoration(
                          hintText: 'Search units...',
                          hintStyle: TextStyle(color: AppColors.textMuted),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brand),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                        ),
                        onChanged: (val) => setModalState(() => query = val),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final unit = filtered[index];
                          final isSelected = unit.id == selectedId;
                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.brand.withAlpha(35)
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected ? AppColors.brand : AppColors.border,
                                ),
                              ),
                              child: Text(
                                unit.symbol,
                                style: TextStyle(
                                  color: isSelected ? AppColors.brand : AppColors.textResult,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            title: Text(
                              AppStrings.unitName(unit),
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: unit.note != null
                                ? Text(
                                    unit.note!,
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                    ),
                                  )
                                : null,
                            trailing: isSelected
                                ? const Icon(Icons.check_circle_rounded, color: AppColors.brand)
                                : (unit.isCustom
                                    ? Icon(Icons.tune_rounded, size: 16, color: AppColors.saveKey)
                                    : null),
                            onTap: () {
                              onSelected(unit.id);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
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
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              provider.isCurrentFavorite ? Icons.star_rounded : Icons.star_border_rounded,
              color: provider.isCurrentFavorite ? AppColors.brand : AppColors.textExpression,
            ),
            tooltip: 'Favorite Pair',
            onPressed: () => provider.toggleFavorite(),
          ),
          if (category.id != UnitCategoryId.currency &&
              category.id != UnitCategoryId.temperature &&
              category.id != UnitCategoryId.fuelEconomy)
            IconButton(
              icon: Icon(Icons.tune_rounded, color: AppColors.textResult),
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
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (category.id == UnitCategoryId.currency)
                  _buildCurrencyStatusBar(context, provider),

                // FROM Card
                _buildInputCard(
                  context: context,
                  provider: provider,
                  units: units,
                  fromUnit: fromUnit,
                ),

                // SWAP Button
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: Material(
                      color: AppColors.brand,
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => provider.swapUnits(),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Icon(Icons.swap_vert_rounded, color: Colors.white, size: 26),
                        ),
                      ),
                    ),
                  ),
                ),

                // TO Card
                _buildOutputCard(
                  context: context,
                  provider: provider,
                  units: units,
                  toUnit: toUnit,
                ),

                const SizedBox(height: 18),

                // ALL UNITS BREAKDOWN Header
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

                // Multi-unit result rows
                ...allResults.map((row) {
                  final isTarget = row.unit.id == toUnit.id;
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 3.5),
                    decoration: BoxDecoration(
                      gradient: AppColors.cardGradient,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isTarget ? AppColors.brand.withAlpha(110) : AppColors.highlightBorder,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                      onTap: () {
                        provider.setToUnit(row.unit.id);
                      },
                      title: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.brand.withAlpha(26),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.brand.withAlpha(70)),
                            ),
                            child: Text(
                              row.unit.symbol,
                              style: const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              AppStrings.unitName(row.unit),
                              style: TextStyle(
                                color: AppColors.textExpression,
                                fontSize: 13,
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
                              color: AppColors.textResult,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: Icon(Icons.copy_rounded, size: 16, color: AppColors.textMuted),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Copy value',
                            onPressed: () => _copyText(context, row.formattedValue, row.unit.symbol),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyStatusBar(BuildContext context, UnitConverterProvider provider) {
    final rates = provider.currencyRates;
    final String statusText;
    final Color badgeColor;

    if (rates == null) {
      statusText = 'Offline · Tap refresh for rates';
      badgeColor = AppColors.iosRed;
    } else {
      final timeStr = DateFormat('d MMM, h:mm a').format(rates.updatedAt);
      statusText = rates.isFromCache
          ? 'Offline rates · $timeStr'
          : 'Live rates · $timeStr';
      badgeColor = rates.isFromCache ? AppColors.brand : AppColors.saveKey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badgeColor.withAlpha(90)),
      ),
      child: Row(
        children: [
          Icon(
            rates?.isFromCache == false ? Icons.cloud_done_rounded : Icons.offline_bolt_rounded,
            color: badgeColor,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(color: badgeColor, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          if (provider.isCurrencyLoading)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand),
            )
          else
            IconButton(
              icon: Icon(Icons.refresh_rounded, color: AppColors.textResult, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: 'Refresh exchange rates',
              onPressed: () async {
                final ok = await provider.refreshCurrencyRates(forceRefresh: true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Exchange rates updated'
                            : 'Offline or API unavailable — using cached rates',
                      ),
                      backgroundColor: AppColors.card,
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildInputCard({
    required BuildContext context,
    required UnitConverterProvider provider,
    required List<UnitDefinition> units,
    required UnitDefinition fromUnit,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.highlightBorder),
        boxShadow: [BoxShadow(color: AppColors.shadowColorLight, blurRadius: 10, offset: const Offset(0, 4))],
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
                child: InkWell(
                  onTap: () => _pickUnit(
                    context: context,
                    units: units,
                    selectedId: fromUnit.id,
                    onSelected: provider.setFromUnit,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.brand.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${fromUnit.symbol} · ${AppStrings.unitName(fromUnit)}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textResult,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.brand, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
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
                  icon: Icon(Icons.cancel_rounded, color: AppColors.textMuted, size: 22),
                  tooltip: 'Clear input',
                  onPressed: () => provider.clearInput(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutputCard({
    required BuildContext context,
    required UnitConverterProvider provider,
    required List<UnitDefinition> units,
    required UnitDefinition toUnit,
  }) {
    final resultText = provider.formattedResult;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.brand.withAlpha(80)),
        boxShadow: [BoxShadow(color: AppColors.shadowColorLight, blurRadius: 10, offset: const Offset(0, 4))],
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
                child: InkWell(
                  onTap: () => _pickUnit(
                    context: context,
                    units: units,
                    selectedId: toUnit.id,
                    onSelected: provider.setToUnit,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.brand.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${toUnit.symbol} · ${AppStrings.unitName(toUnit)}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textResult,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.brand, size: 18),
                      ],
                    ),
                  ),
                ),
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
                    style: const TextStyle(
                      color: AppColors.brand,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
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
                        content: Text('Saved to conversion history', style: TextStyle(color: AppColors.textResult)),
                        backgroundColor: AppColors.card,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
              IconButton(
                icon: Icon(Icons.copy_rounded, color: AppColors.textResult, size: 21),
                tooltip: 'Copy result',
                onPressed: () => _copyText(context, resultText, toUnit.symbol),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
