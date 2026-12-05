import 'package:flutter/material.dart';
import '../models/history_model.dart';

/// Compact colored icon/label badge for a payment type (`cash`, `mobile`, `credit`),
/// optionally displaying a formatted amount when used in daily breakdowns.
class PaymentTypeBadge extends StatelessWidget {
  final String paymentType;
  final String? amountText;
  final double fontSize;
  final bool showDropdownIcon;

  const PaymentTypeBadge({
    super.key,
    required this.paymentType,
    this.amountText,
    this.fontSize = 11,
    this.showDropdownIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = PaymentType.normalize(paymentType);
    final color = PaymentType.color(normalized);
    final label = PaymentType.label(normalized);
    final text = amountText != null ? '$label: $amountText' : label;

    final compact = fontSize <= 10.5;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 7,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(compact ? 6 : 7),
        border: Border.all(color: color.withAlpha(95)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(PaymentType.icon(normalized), size: fontSize + 1, color: color),
          SizedBox(width: compact ? 3 : 4),
          Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (showDropdownIcon) ...[
            const SizedBox(width: 1),
            Icon(Icons.arrow_drop_down_rounded, size: fontSize + 3, color: color),
          ],
        ],
      ),
    );
  }
}
