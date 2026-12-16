import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/unit_converter_provider.dart';

/// Displays live/offline rate status, sheet "Last updated" date, and manual refresh control.
class CurrencyStatusBar extends StatelessWidget {
  final UnitConverterProvider provider;

  const CurrencyStatusBar({super.key, required this.provider});

  String _formatSheetUpdatedDate(DateTime date) {
    final local = date.toLocal();
    if (local.hour == 0 && local.minute == 0 && local.second == 0) {
      return DateFormat('d MMM yyyy').format(local);
    }
    return DateFormat('d MMM yyyy, h:mm a').format(local);
  }

  @override
  Widget build(BuildContext context) {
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
}
