import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/history_model.dart';
import '../providers/calculator_provider.dart';
import '../providers/history_provider.dart';
import '../utils/constants.dart';
import '../utils/format_number.dart';
import '../widgets/history_tile.dart';
import '../widgets/payment_type_badge.dart';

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

  int _calculateTotalMinor(List<HistoryModel> sales) {
    return sales.fold<int>(0, (sum, item) => sum + item.resultMinor);
  }

  Map<String, int> _calculateBreakdownMinor(List<HistoryModel> sales) {
    final map = <String, int>{
      PaymentType.cash: 0,
      PaymentType.mobile: 0,
      PaymentType.credit: 0,
    };
    for (final item in sales) {
      final type = PaymentType.normalize(item.paymentType);
      map[type] = (map[type] ?? 0) + item.resultMinor;
    }
    return map;
  }

  Future<bool> _confirmDeleteSale(BuildContext context, HistoryModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          "Delete Sale?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Delete "${item.expression} = ${item.result}" from history?',
          style: const TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("CANCEL", style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("DELETE"),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _confirmDeleteDate(BuildContext context, HistoryProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          "Delete Day History?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Delete all sales for "${widget.title}"?',
          style: const TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("CANCEL", style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("DELETE ALL"),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await provider.deleteByDate(widget.dateKey);
      if (context.mounted) {
        context.read<CalculatorProvider>().loadRecentSaved();
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<HistoryProvider>();
    final sales = historyProvider.dateSales;
    final totalMinor = _calculateTotalMinor(sales);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (sales.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.iosRed),
              tooltip: "Delete Day Sales",
              onPressed: () => _confirmDeleteDate(context, historyProvider),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: historyProvider.isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
            : sales.isEmpty
                ? const Center(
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
                          // Daily summary header
                          Container(
                            margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: AppColors.cardGradient,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.highlightBorder),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "${sales.length} ${sales.length == 1 ? 'sale' : 'sales'}",
                                      style: const TextStyle(
                                        color: AppColors.textExpression,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      "Total: ${FormatNumber.fromMinorUnits(totalMinor)}",
                                      style: const TextStyle(
                                        color: AppColors.saveKey,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface.withAlpha(150),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Builder(
                                    builder: (context) {
                                      final breakdown = _calculateBreakdownMinor(sales);
                                      return Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: PaymentType.all.map((type) {
                                          return PaymentTypeBadge(
                                            paymentType: type,
                                            amountText: FormatNumber.fromMinorUnits(breakdown[type] ?? 0),
                                            fontSize: 12,
                                          );
                                        }).toList(),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // List of sales numbers for this date
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.only(top: 4, bottom: 24),
                              itemCount: sales.length,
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
                                  onChangePaymentType: (newType) async {
                                    final updated = item.copyWith(paymentType: newType);
                                    await historyProvider.updateOne(updated);
                                    if (context.mounted) {
                                      await context.read<CalculatorProvider>().syncExternalUpdate(updated);
                                    }
                                  },
                                  onDelete: () async {
                                    if (item.id != null) {
                                      await historyProvider.deleteOne(item.id!);
                                      if (context.mounted) {
                                        context.read<CalculatorProvider>().loadRecentSaved();
                                      }
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
