import 'package:flutter/material.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/unit_model.dart';

/// Modal bottom sheet allowing search & selection of source/target units.
Future<void> showUnitPickerSheet({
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
