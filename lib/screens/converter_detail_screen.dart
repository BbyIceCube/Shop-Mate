import 'dart:ui' show ImageFilter;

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
                          prefixIcon: Icon(Icons.search, color: AppColors.textExpression),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                        ),
                        onChanged: (val) => setModalState(() => query = val),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.border),
                        itemBuilder: (_, index) {
                          final unit = filtered[index];
                          final isSelected = unit.id == selectedId;
                          return ListTile(
                            leading: SizedBox(
                              width: 52,
                              child: Text(
                                unit.symbol,
                                style: TextStyle(
                                  color: isSelected ? AppColors.brand : AppColors.textExpression,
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
                                ? Icon(Icons.check, color: AppColors.brand)
                                : (unit.isCustom
                                    ? Icon(Icons.tune, size: 16, color: AppColors.saveKey)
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
      body: _buildBodyWithFirstInstallGate(
        context: context,
        isCurrency: category.id == UnitCategoryId.currency,
        provider: provider,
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
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                            onTap: () {
                              provider.setToUnit(row.unit.id);
                            },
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
                                  onPressed: () => _copyText(context, row.formattedValue, row.unit.symbol),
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

  Widget _buildBodyWithFirstInstallGate({
    required BuildContext context,
    required bool isCurrency,
    required UnitConverterProvider provider,
    required Widget child,
  }) {
    if (!isCurrency || provider.currencyRates != null) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        AbsorbPointer(child: child),
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                color: AppColors.surface.withAlpha(140),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Material(
                color: AppColors.card,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: provider.isCurrencyLoading
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.brand),
                            const SizedBox(height: 14),
                            Text(
                              'Loading exchange rates...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off_rounded, color: AppColors.brand, size: 32),
                            const SizedBox(height: 12),
                            Text(
                              'Turn on internet first',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () => provider.refreshCurrencyRates(forceRefresh: true),
                              icon: Icon(Icons.refresh, size: 18, color: AppColors.brand),
                              label: Text(
                                'Retry',
                                style: TextStyle(
                                  color: AppColors.brand,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: AppColors.brand),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatSheetUpdatedDate(DateTime date) {
    final local = date.toLocal();
    if (local.hour == 0 && local.minute == 0 && local.second == 0) {
      return DateFormat('d MMM yyyy').format(local);
    }
    return DateFormat('d MMM yyyy, h:mm a').format(local);
  }

  Widget _buildCurrencyStatusBar(BuildContext context, UnitConverterProvider provider) {
    final rates = provider.currencyRates;
    final String statusTitle;
    final String? lastUpdatedText;
    final Color badgeColor;

    if (rates == null) {
      statusTitle = 'Offline · Tap refresh for rates';
      lastUpdatedText = null;
      badgeColor = AppColors.iosRed;
    } else {
      final sheetDate = rates.sourceUpdatedAt ?? rates.updatedAt;
      statusTitle = rates.isFromCache ? 'Offline rates' : 'Live rates';
      lastUpdatedText = 'Last updated: ${_formatSheetUpdatedDate(sheetDate)}';
      badgeColor = rates.isFromCache ? AppColors.brand : AppColors.saveKey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            rates?.isFromCache == false ? Icons.cloud_done : Icons.offline_bolt,
            color: badgeColor,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusTitle,
                  style: TextStyle(color: badgeColor, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                if (lastUpdatedText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    lastUpdatedText,
                    style: TextStyle(
                      color: AppColors.textExpression,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (provider.isCurrencyLoading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand),
            )
          else
            IconButton(
              icon: Icon(Icons.refresh, color: AppColors.textResult, size: 20),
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
                child: InkWell(
                  onTap: () => _pickUnit(
                    context: context,
                    units: units,
                    selectedId: fromUnit.id,
                    onSelected: provider.setFromUnit,
                  ),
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
                            '${fromUnit.symbol} · ${AppStrings.unitName(fromUnit)}',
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

  Widget _buildOutputCard({
    required BuildContext context,
    required UnitConverterProvider provider,
    required List<UnitDefinition> units,
    required UnitDefinition toUnit,
  }) {
    final resultText = provider.formattedResult;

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
                            '${toUnit.symbol} · ${AppStrings.unitName(toUnit)}',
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
                        content: Text('Saved to conversion history', style: TextStyle(color: AppColors.textResult)),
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
                onPressed: () => _copyText(context, resultText, toUnit.symbol),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
