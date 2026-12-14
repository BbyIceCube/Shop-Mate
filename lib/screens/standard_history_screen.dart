import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/history_model.dart';
import '../providers/standard_calculator_provider.dart';
import '../utils/constants.dart';

/// Standalone History screen for standard Calculator mode (no shopping/sales terms).
class StandardHistoryScreen extends StatelessWidget {
  const StandardHistoryScreen({super.key});

  Future<bool> _confirmDeleteItem(BuildContext context, HistoryModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          'Delete Calculation?',
          style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Delete "${item.expression} = ${item.result}" from history?',
          style: TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('CANCEL', style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    StandardCalculatorProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          'Clear All History?',
          style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Delete all saved calculations from history?',
          style: TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('CANCEL', style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CLEAR ALL'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.clearAllHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StandardCalculatorProvider>();
    final items = provider.history;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('History'),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep_outlined, color: AppColors.iosRed),
              tooltip: 'Clear History',
              onPressed: () => _confirmClearAll(context, provider),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: AppColors.textMuted),
                  const SizedBox(height: 14),
                  Text(
                    'No History Yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textResult,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Evaluated calculations will appear here.',
                    style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Container(
                  color: AppColors.card,
                  child: ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: AppColors.border,
                    ),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final timeStr = DateFormat('d MMM, h:mm a').format(item.createdAt);
                      return Dismissible(
                        key: ValueKey(item.id ?? item.createdAt.millisecondsSinceEpoch),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => _confirmDeleteItem(context, item),
                        onDismissed: (_) {
                          if (item.id != null) {
                            provider.deleteHistoryItem(item.id!);
                          }
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          color: AppColors.iosRed,
                          child: const Icon(Icons.delete, color: Colors.white, size: 22),
                        ),
                        child: InkWell(
                          onTap: () {
                            provider.restoreSaved(item);
                            Navigator.pop(context);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.expression} = ${item.result}',
                                        style: TextStyle(
                                          color: AppColors.textResult,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        timeStr,
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 19,
                                    color: AppColors.iosRed,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    if (item.id != null &&
                                        await _confirmDeleteItem(context, item)) {
                                      await provider.deleteHistoryItem(item.id!);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
    );
  }
}
