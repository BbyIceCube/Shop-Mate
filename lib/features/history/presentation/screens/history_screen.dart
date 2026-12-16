import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format_number.dart';
import '../../../../core/utils/route_transitions.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../calculator/presentation/providers/calculator_provider.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../domain/history_model.dart';
import '../providers/history_provider.dart';
import '../widgets/compact_date_picker_dialog.dart';
import 'date_sales_screen.dart';

/// History screen displaying sales grouped by date; tapping a date opens its sales list page.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int? _searchedDateKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryProvider>().loadSummaries();
    });
  }

  Future<void> _pickSearchDate(
    BuildContext context,
    List<DailySummary> summaries,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var firstDate = DateTime(2020);
    var lastDate = today;

    for (final s in summaries) {
      if (s.date.isBefore(firstDate)) firstDate = s.date;
      if (s.date.isAfter(lastDate)) lastDate = s.date;
    }

    var initialDate = _searchedDateKey != null
        ? FormatNumber.dateTimeFromDateKey(_searchedDateKey!)
        : (summaries.isNotEmpty ? summaries.first.date : today);
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showCompactDatePickerDialog(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null && mounted) {
      setState(() {
        _searchedDateKey = FormatNumber.dateKeyFromDateTime(picked);
      });
    }
  }

  Future<void> _confirmClearAll(BuildContext context, HistoryProvider provider) async {
    final confirmed = await showDestructiveConfirmDialog(
      context: context,
      title: "Clear All History?",
      message:
          "This will permanently delete all saved calculations from the database. This action cannot be undone.",
      confirmLabel: "CLEAR ALL",
    );
    if (confirmed && context.mounted) {
      await provider.deleteAll();
      if (context.mounted) {
        context.read<CalculatorProvider>().onExternalDelete(deletedAll: true);
      }
    }
  }

  String _formatDateTitle(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date.isAtSameMomentAs(today)) {
      return "${AppStrings.today} — ${DateFormat('d MMM yyyy').format(date)}";
    } else if (date.isAtSameMomentAs(yesterday)) {
      return "${AppStrings.yesterday} — ${DateFormat('d MMM yyyy').format(date)}";
    }
    if (AppStrings.isMyanmar) {
      return "${AppStrings.weekdayName(date.weekday)}, ${DateFormat('d MMM yyyy').format(date)}";
    }
    return DateFormat('EEEE, d MMM yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final historyProvider = context.watch<HistoryProvider>();
    final rawSummaries = historyProvider.dailySummaries;
    final orderedSummaries = historyProvider.summariesWithPinnedDate(_searchedDateKey);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              AppStrings.saleHistory,
              style: TextStyle(
                color: AppColors.textResult,
                fontWeight: FontWeight.w600,
                fontSize: 18,
                letterSpacing: -0.2,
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
          icon: Icon(Icons.arrow_back, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            key: const Key('history_date_search_button'),
            icon: Icon(
              _searchedDateKey != null ? Icons.event_available : Icons.calendar_today,
              color: _searchedDateKey != null ? AppColors.brand : AppColors.textResult,
            ),
            tooltip: AppStrings.searchByDate,
            onPressed: () => _pickSearchDate(context, rawSummaries),
          ),
          if (rawSummaries.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep_outlined, color: AppColors.iosRed),
              tooltip: AppStrings.clearAllHistory,
              onPressed: () => _confirmClearAll(context, historyProvider),
            ),
        ],
      ),
      body: historyProvider.isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.brand))
          : rawSummaries.isEmpty
              ? _buildEmptyState()
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Container(
                      color: AppColors.card,
                      child: ListView.separated(
                        itemCount: orderedSummaries.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.border,
                        ),
                        itemBuilder: (context, index) {
                          final summary = orderedSummaries[index];
                          final isSearched =
                              _searchedDateKey != null && summary.dateKey == _searchedDateKey;
                          return _buildDateCard(context, summary, isSearched: isSearched);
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
      buildSlideFadeRoute(
        DateSalesScreen(
          dateKey: summary.dateKey,
          title: title,
        ),
      ),
    );
  }

  Widget _buildDateCard(
    BuildContext context,
    DailySummary summary, {
    bool isSearched = false,
  }) {
    final title = _formatDateTitle(summary.date);

    return Container(
      decoration: BoxDecoration(
        color: isSearched
            ? AppColors.brand.withAlpha(AppColors.isLightMode ? 12 : 22)
            : AppColors.card,
        border: isSearched
            ? Border(left: BorderSide(color: AppColors.brand, width: 3))
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: summary.saleCount > 0 ? () => _openDateSales(context, summary, title) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  isSearched ? Icons.event_available : Icons.calendar_today_outlined,
                  size: 19,
                  color: isSearched ? AppColors.brand : AppColors.textMuted,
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
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textResult,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        AppStrings.saleCountText(summary.saleCount),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.saveKey.withAlpha(AppColors.isLightMode ? 16 : 24),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.saveKey.withAlpha(75)),
                    ),
                    child: Text(
                      "${AppStrings.total}: ${summary.formattedTotal}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.saveKey,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                if (isSearched) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    key: const Key('clear_date_search'),
                    icon: Icon(Icons.close, color: AppColors.textMuted, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _searchedDateKey = null),
                  ),
                ],
                if (summary.saleCount > 0) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ],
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
          Icon(Icons.history, size: 64, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            "No Sale History Yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textResult,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Saved bills will appear here.",
            style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
