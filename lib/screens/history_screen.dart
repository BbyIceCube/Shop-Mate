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

    var tempDate = initialDate;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) {
        final base = Theme.of(ctx);
        return Theme(
          data: base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              primary: AppColors.brand,
              onPrimary: Colors.white,
              surface: AppColors.card,
              onSurface: AppColors.textResult,
            ),
          ),
          child: StatefulBuilder(
            builder: (ctx, setDlgState) => Dialog(
              backgroundColor: AppColors.card,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppColors.border),
              ),
              child: SizedBox(
                key: const Key('compact_date_picker_box'),
                width: 292,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_month_rounded,
                                size: 16,
                                color: AppColors.brand,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  AppStrings.searchByDate,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textResult,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                DateFormat('d MMM yyyy').format(tempDate),
                                style: const TextStyle(
                                  color: AppColors.brand,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 328,
                            child: CalendarDatePicker(
                              initialDate: tempDate,
                              firstDate: firstDate,
                              lastDate: lastDate,
                              onDateChanged: (date) => setDlgState(() => tempDate = date),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    foregroundColor: AppColors.textExpression,
                                    side: BorderSide(color: AppColors.border),
                                    minimumSize: const Size(0, 44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text(
                                    "Cancel",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => Navigator.pop(ctx, tempDate),
                                  child: const Text(
                                    "OK",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _searchedDateKey = FormatNumber.dateKeyFromDateTime(picked);
      });
    }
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
                context.read<CalculatorProvider>().onExternalDelete(deletedAll: true);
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
    final List<DailySummary> orderedSummaries;
    if (_searchedDateKey != null && rawSummaries.isNotEmpty) {
      final matchIdx = rawSummaries.indexWhere((s) => s.dateKey == _searchedDateKey);
      if (matchIdx != -1) {
        orderedSummaries = [
          rawSummaries[matchIdx],
          ...rawSummaries.where((s) => s.dateKey != _searchedDateKey),
        ];
      } else {
        orderedSummaries = [
          DailySummary(
            dateKey: _searchedDateKey!,
            date: FormatNumber.dateTimeFromDateKey(_searchedDateKey!),
            saleCount: 0,
            totalMinor: 0,
          ),
          ...rawSummaries,
        ];
      }
    } else {
      orderedSummaries = rawSummaries;
    }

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
          IconButton(
            key: const Key('history_date_search_button'),
            icon: Icon(
              _searchedDateKey != null
                  ? Icons.event_available_rounded
                  : Icons.calendar_month_rounded,
              color: _searchedDateKey != null ? AppColors.brand : AppColors.textResult,
            ),
            tooltip: AppStrings.searchByDate,
            onPressed: () => _pickSearchDate(context, rawSummaries),
          ),
          if (rawSummaries.isNotEmpty)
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
            : rawSummaries.isEmpty
                ? _buildEmptyState()
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 10, bottom: 24),
                        itemCount: orderedSummaries.length,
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

  Widget _buildDateCard(
    BuildContext context,
    DailySummary summary, {
    bool isSearched = false,
  }) {
    final title = _formatDateTitle(summary.date);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSearched ? AppColors.brand.withAlpha(180) : AppColors.highlightBorder,
          width: isSearched ? 1.4 : 1.0,
        ),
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
          onTap: summary.saleCount > 0 ? () => _openDateSales(context, summary, title) : null,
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
                  child: Icon(
                    isSearched ? Icons.event_available_rounded : Icons.calendar_today_rounded,
                    size: 15,
                    color: AppColors.brand,
                  ),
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
                if (isSearched)
                  IconButton(
                    key: const Key('clear_date_search'),
                    icon: Icon(Icons.close_rounded, color: AppColors.textMuted, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _searchedDateKey = null),
                  ),
                if (isSearched && summary.saleCount > 0) const SizedBox(width: 6),
                if (summary.saleCount > 0)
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
