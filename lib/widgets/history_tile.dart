import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/history_model.dart';
import '../utils/constants.dart';
import 'payment_type_badge.dart';

/// Compact single-line item tile for the calculation history list.
class HistoryTile extends StatelessWidget {
  final HistoryModel item;
  final int? saleNumber;
  final VoidCallback onTap;
  final Future<bool> Function()? confirmDelete;
  final VoidCallback onDelete;
  final ValueChanged<String>? onChangePaymentType;

  const HistoryTile({
    super.key,
    required this.item,
    this.saleNumber,
    required this.onTap,
    this.confirmDelete,
    required this.onDelete,
    this.onChangePaymentType,
  });

  @override
  Widget build(BuildContext context) {
    final formattedTime = DateFormat('h:mm a').format(item.createdAt);

    return Dismissible(
      key: ValueKey(item.id ?? item.createdAt.millisecondsSinceEpoch),
      direction: DismissDirection.endToStart,
      confirmDismiss: confirmDelete != null ? (_) => confirmDelete!() : null,
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16.0),
        decoration: BoxDecoration(
          color: AppColors.iosRed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_forever, color: Colors.white, size: 22),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.highlightBorder, width: 1),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
              child: Row(
                children: [
                  if (saleNumber != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.brand.withAlpha(26),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.brand.withAlpha(70)),
                      ),
                      child: Text(
                        "#$saleNumber",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: "${item.expression} ",
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textExpression,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: "= ${item.result}",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textResult,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (onChangePaymentType != null)
                    PopupMenuButton<String>(
                      tooltip: 'Change payment method',
                      padding: EdgeInsets.zero,
                      color: AppColors.cardTop,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.highlightBorder),
                      ),
                      onSelected: onChangePaymentType,
                      itemBuilder: (context) => PaymentType.all.map((type) {
                        final isCurrent = PaymentType.normalize(item.paymentType) == type;
                        final color = PaymentType.color(type);
                        return PopupMenuItem<String>(
                          value: type,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(PaymentType.icon(type), size: 17, color: color),
                              const SizedBox(width: 10),
                              Text(
                                PaymentType.label(type),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 10),
                                Icon(Icons.check_rounded, size: 16, color: color),
                              ],
                            ],
                          ),
                        );
                      }).toList(),
                      child: PaymentTypeBadge(
                        paymentType: item.paymentType,
                        fontSize: 10,
                        showDropdownIcon: true,
                      ),
                    )
                  else
                    PaymentTypeBadge(
                      paymentType: item.paymentType,
                      fontSize: 10,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    formattedTime,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.iosRed),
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
                  tooltip: "Delete record",
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
