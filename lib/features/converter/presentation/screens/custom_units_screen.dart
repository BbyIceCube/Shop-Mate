import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../domain/unit_definitions.dart';
import '../../domain/unit_model.dart';
import '../providers/unit_converter_provider.dart';

/// Management screen for shopkeeper custom packaging rules (box/carton/pack)
/// and custom units across measurement categories.
class CustomUnitsScreen extends StatelessWidget {
  final int initialTab;

  const CustomUnitsScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final provider = context.watch<UnitConverterProvider>();

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          elevation: 0,
          title: Text(
            'Custom Units & Packaging',
            style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppColors.textResult),
            onPressed: () => Navigator.pop(context),
          ),
          bottom: TabBar(
            indicatorColor: AppColors.brand,
            labelColor: AppColors.brand,
            unselectedLabelColor: AppColors.textExpression,
            tabs: const [
              Tab(icon: Icon(Icons.inventory_2_outlined, size: 18), text: 'Packaging'),
              Tab(icon: Icon(Icons.tune, size: 18), text: 'Custom Units'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPackagingTab(context, provider),
            _buildCustomUnitsTab(context, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildPackagingTab(BuildContext context, UnitConverterProvider provider) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add Packaging Rule (e.g. 1 box = 24 pcs)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _showPackagingDialog(context, provider),
                ),
              ),
            ),
            Expanded(
              child: provider.customPackaging.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Default rules active:\n1 pair = 2 pcs • 1 dozen = 12 pcs\n1 score = 20 pcs • 1 gross = 144 pcs\n1 box = 12 pcs • 1 carton = 12 boxes\n\nTap above to customize box, carton, pack, or bundle!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
                        ),
                      ),
                    )
                  : Container(
                      color: AppColors.card,
                      child: ListView.separated(
                        itemCount: provider.customPackaging.length,
                        separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final pkg = provider.customPackaging[index];
                          return ListTile(
                            leading: Icon(Icons.inventory_2_outlined, color: AppColors.brand),
                            title: Text(
                              pkg.name,
                              style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '1 ${pkg.parentUnit} = ${pkg.quantity} ${pkg.childUnit}',
                              style: TextStyle(color: AppColors.saveKey, fontSize: 13),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, color: AppColors.brand, size: 20),
                                  onPressed: () => _showPackagingDialog(context, provider, existing: pkg),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: AppColors.iosRed, size: 20),
                                  onPressed: () {
                                    if (pkg.id != null) {
                                      provider.deleteCustomPackaging(pkg.id!);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomUnitsTab(BuildContext context, UnitConverterProvider provider) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.saveKey,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add Custom Unit',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _showCustomUnitDialog(context, provider),
                ),
              ),
            ),
            Expanded(
              child: provider.customUnits.isEmpty
                  ? Center(
                      child: Text(
                        'No custom units created yet.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                      ),
                    )
                  : Container(
                      color: AppColors.card,
                      child: ListView.separated(
                        itemCount: provider.customUnits.length,
                        separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final unit = provider.customUnits[index];
                          final cat = UnitDefinitions.categoryFromName(unit.category);
                          return ListTile(
                            leading: Icon(cat?.icon ?? Icons.tune, color: AppColors.saveKey),
                            title: Text(
                              '${unit.name} (${unit.symbol})',
                              style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${cat != null ? AppStrings.categoryName(cat.id, cat.name) : unit.category} • 1 ${unit.symbol} = ${unit.conversionFactor} ${unit.baseUnit}',
                              style: TextStyle(color: AppColors.textExpression, fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: Icon(Icons.delete_outline, color: AppColors.iosRed, size: 20),
                              onPressed: () {
                                if (unit.id != null) {
                                  provider.deleteCustomUnit(unit.id!);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPackagingDialog(
    BuildContext context,
    UnitConverterProvider provider, {
    CustomPackaging? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final parentCtrl = TextEditingController(text: existing?.parentUnit ?? 'box');
    final childCtrl = TextEditingController(text: existing?.childUnit ?? 'pcs');
    final qtyCtrl = TextEditingController(text: existing?.quantity.toString() ?? '24');
    String? errorMsg;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.border),
          ),
          title: Text(
            existing == null ? 'Add Packaging Rule' : 'Edit Packaging Rule',
            style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dlgField(nameCtrl, 'Label (e.g. Noodle Box)'),
                const SizedBox(height: 10),
                _dlgField(parentCtrl, 'Parent Unit (e.g. box, carton, bundle)'),
                const SizedBox(height: 10),
                _dlgField(qtyCtrl, 'Quantity per parent (e.g. 24)', isNumeric: true),
                const SizedBox(height: 10),
                _dlgField(childCtrl, 'Child Unit (e.g. pcs, box)'),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(errorMsg!, style: TextStyle(color: AppColors.iosRed, fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('CANCEL', style: TextStyle(color: AppColors.brand)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final qty = double.tryParse(qtyCtrl.text.trim()) ?? -1;
                final err = await provider.saveCustomPackaging(
                  editingId: existing?.id,
                  name: nameCtrl.text,
                  parentUnit: parentCtrl.text,
                  childUnit: childCtrl.text,
                  quantity: qty,
                );
                if (err != null) {
                  setDlgState(() => errorMsg = err);
                } else if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomUnitDialog(BuildContext context, UnitConverterProvider provider) {
    final editableCategories = UnitDefinitions.categories
        .where((c) =>
            c.id != UnitCategoryId.currency &&
            c.id != UnitCategoryId.temperature &&
            c.id != UnitCategoryId.fuelEconomy)
        .toList();

    UnitCategoryId selectedCat = editableCategories.first.id;
    final nameCtrl = TextEditingController();
    final symbolCtrl = TextEditingController();
    final factorCtrl = TextEditingController();
    String? errorMsg;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final catObj = UnitDefinitions.getCategory(selectedCat);
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.border),
            ),
            title: Text(
              'Add Custom Unit',
              style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<UnitCategoryId>(
                    initialValue: selectedCat,
                    dropdownColor: AppColors.card,
                    style: TextStyle(color: AppColors.textResult),
                    decoration: InputDecoration(
                      labelText: 'Category',
                      labelStyle: TextStyle(color: AppColors.textMuted),
                    ),
                    items: editableCategories
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(AppStrings.categoryName(c.id, c.name)),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDlgState(() => selectedCat = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  _dlgField(nameCtrl, 'Unit Name (e.g. Rice Sack)'),
                  const SizedBox(height: 10),
                  _dlgField(symbolCtrl, 'Symbol (e.g. sack)'),
                  const SizedBox(height: 10),
                  _dlgField(
                    factorCtrl,
                    '1 unit = ? ${catObj.baseUnitSymbol}',
                    isNumeric: true,
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(errorMsg!, style: TextStyle(color: AppColors.iosRed, fontSize: 12)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('CANCEL', style: TextStyle(color: AppColors.brand)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.saveKey,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final factor = double.tryParse(factorCtrl.text.trim()) ?? -1;
                  final err = await provider.addCustomUnit(
                    name: nameCtrl.text,
                    symbol: symbolCtrl.text,
                    category: selectedCat,
                    baseUnit: catObj.baseUnitSymbol,
                    conversionFactor: factor,
                  );
                  if (err != null) {
                    setDlgState(() => errorMsg = err);
                  } else if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('CREATE'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dlgField(TextEditingController ctrl, String hint, {bool isNumeric = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: TextStyle(color: AppColors.textResult),
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: TextStyle(color: AppColors.textMuted, fontSize: 13),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}
