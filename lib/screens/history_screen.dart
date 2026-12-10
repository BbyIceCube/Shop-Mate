import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/history_model.dart';
import '../providers/calculator_provider.dart';
import '../providers/history_provider.dart';
import '../providers/language_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import '../utils/format_number.dart';
import 'date_sales_screen.dart';

/// History screen displaying sales grouped by date; tapping a date opens its sales list page.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryProvider>().loadSummaries();
    });
  }

  void _confirmClearAll(BuildContext context, HistoryProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          "Clear All History?",
          style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
        ),
        content: Text(
          "This will permanently delete all saved calculations from the database. This action cannot be undone.",
          style: TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCEL", style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.deleteAll();
              if (context.mounted) {
                context.read<CalculatorProvider>().loadRecentSaved();
              }
            },
            child: const Text("CLEAR ALL"),
          ),
        ],
      ),
    );
  }

  String _formatDateTitle(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date.isAtSameMomentAs(today)) {
      return "${AppStrings.today} — ${DateFormat('d MMM yyyy').format(date)}";
    } else if (date.isAtSameMomentAs(yesterday)) {
      return "Yesterday — ${DateFormat('d MMM yyyy').format(date)}";
    }
    return DateFormat('EEEE, d MMM yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final historyProvider = context.watch<HistoryProvider>();
    final summaries = historyProvider.dailySummaries;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Row(
          children: [
            Text(
              AppStrings.saleHistory,
              style: TextStyle(
                color: AppColors.textResult,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            if (historyProvider.dbSizeBytes > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  FormatNumber.formatBytes(historyProvider.dbSizeBytes),
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (summaries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.iosRed),
              tooltip: AppStrings.clearAllHistory,
              onPressed: () => _confirmClearAll(context, historyProvider),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
        child: historyProvider.isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
            : summaries.isEmpty
                ? _buildEmptyState()
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 10, bottom: 24),
                        itemCount: summaries.length,
                        itemBuilder: (context, index) {
                          final summary = summaries[index];
                          return _buildDateCard(context, summary);
                        },
                      ),
                    ),
                  ),
      ),
    );
  }

  void _openDateSales(BuildContext context, DailySummary summary, String title) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => DateSalesScreen(
          dateKey: summary.dateKey,
          title: title,
        ),
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  Widget _buildDateCard(BuildContext context, DailySummary summary) {
    final title = _formatDateTitle(summary.date);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.highlightBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColorLight,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openDateSales(context, summary, title),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.brand.withAlpha(28),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.brand.withAlpha(65)),
                  ),
                  child: const Icon(Icons.calendar_today_rounded, size: 15, color: AppColors.brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textResult,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text(
                            AppStrings.saleCountText(summary.saleCount),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textExpression,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.saveKey.withAlpha(24),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.saveKey.withAlpha(70)),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "${AppStrings.total}: ${summary.formattedTotal}",
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.saveKey,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.textExpression,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_rounded, size: 72, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            "No Saved Sales",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textResult,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Saved customer bills will appear in date dropdowns.",
            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
