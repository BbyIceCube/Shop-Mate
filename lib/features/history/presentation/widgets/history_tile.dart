import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../domain/history_model.dart';

/// Compact single-line item tile for the calculation history list.
class HistoryTile extends StatelessWidget {
  final HistoryModel item;
  final int? saleNumber;
  final VoidCallback onTap;
  final Future<bool> Function()? confirmDelete;
  final VoidCallback onDelete;

  const HistoryTile({
    super.key,
    required this.item,
    this.saleNumber,
    required this.onTap,
    this.confirmDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final formattedTime = DateFormat('h:mm a').format(item.createdAt);

    return Dismissible(
      key: ValueKey(item.id ?? item.createdAt.millisecondsSinceEpoch),
      direction: DismissDirection.endToStart,
      confirmDismiss: confirmDelete != null ? (_) => confirmDelete!() : null,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16.0),
        color: AppColors.iosRed,
        child: const Icon(Icons.delete, color: Colors.white, size: 22),
      ),
      child: Material(
        color: AppColors.card,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                if (saleNumber != null) ...[
                  Text(
                    "#$saleNumber",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          "${item.expression} ",
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textExpression,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        "= ${item.result}",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textResult,
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formattedTime,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(Icons.delete_outline, size: 19, color: AppColors.iosRed),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    if (confirmDelete != null) {
                      final confirmed = await confirmDelete!();
                      if (!confirmed) return;
                    }
                    onDelete();
                  },
                  tooltip: AppStrings.deleteRecord,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
