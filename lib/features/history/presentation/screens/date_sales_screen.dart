import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format_number.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../calculator/presentation/providers/calculator_provider.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../domain/history_model.dart';
import '../providers/history_provider.dart';
import '../widgets/history_tile.dart';

/// Detail page displaying all saved sales for a specific calendar date.
class DateSalesScreen extends StatefulWidget {
  final int dateKey;
  final String title;

  const DateSalesScreen({
    super.key,
    required this.dateKey,
    required this.title,
  });

  @override
  State<DateSalesScreen> createState() => _DateSalesScreenState();
}

class _DateSalesScreenState extends State<DateSalesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HistoryProvider>().loadByDate(widget.dateKey);
      }
    });
  }

  Future<bool> _confirmDeleteSale(BuildContext context, HistoryModel item) {
    return showDestructiveConfirmDialog(
      context: context,
      title: "Delete Sale?",
      message: 'Delete "${item.expression} = ${item.result}" from history?',
      confirmLabel: "DELETE",
    );
  }

  Future<void> _confirmDeleteDate(BuildContext context, HistoryProvider provider) async {
    final confirmed = await showDestructiveConfirmDialog(
      context: context,
      title: "Delete Day History?",
      message: 'Delete all sales for "${widget.title}"?',
      confirmLabel: "DELETE ALL",
    );

    if (confirmed && context.mounted) {
      await provider.deleteByDate(widget.dateKey);
      if (context.mounted) {
        context.read<CalculatorProvider>().onExternalDelete(deletedDateKey: widget.dateKey);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final historyProvider = context.watch<HistoryProvider>();
    final sales = historyProvider.dateSales;
    final totalMinor = historyProvider.dateSalesTotalMinor;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Text(
          widget.title,
          style: TextStyle(
            color: AppColors.textResult,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (sales.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep_outlined, color: AppColors.iosRed),
              tooltip: "Delete Day Sales",
              onPressed: () => _confirmDeleteDate(context, historyProvider),
            ),
        ],
      ),
      body: historyProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.brand))
          : sales.isEmpty
              ? Center(
                  child: Text(
                    "No sales for this date",
                    style: TextStyle(color: AppColors.textMuted, fontSize: 15),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            border: Border(
                              bottom: BorderSide(color: AppColors.border, width: 1),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.saleCountText(sales.length),
                                style: TextStyle(
                                  color: AppColors.textExpression,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    "${AppStrings.total}: ${FormatNumber.fromMinorUnits(totalMinor)}",
                                    style: TextStyle(
                                      color: AppColors.saveKey,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Container(
                            color: AppColors.card,
                            child: ListView.separated(
                              itemCount: sales.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: AppColors.border,
                              ),
                              itemBuilder: (context, index) {
                                final item = sales[index];
                                return HistoryTile(
                                  item: item,
                                  saleNumber: index + 1,
                                  confirmDelete: () => _confirmDeleteSale(context, item),
                                  onTap: () {
                                    context.read<CalculatorProvider>().restoreSaved(item);
                                    Navigator.popUntil(context, (route) => route.isFirst);
                                  },
                                  onDelete: () async {
                                    if (item.id != null) {
                                      await historyProvider.deleteOne(item.id!);
                                      if (context.mounted) {
                                        context.read<CalculatorProvider>().onExternalDelete(
                                              deletedId: item.id,
                                            );
                                      }
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
