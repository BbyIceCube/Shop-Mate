import 'package:flutter/material.dart';
import '../models/history_model.dart';
import '../utils/format_number.dart';

/// Compact colored icon/label badge for a payment type (`cash`, `mobile`, `credit`),
/// optionally displaying a formatted amount (or icon + amount only when [showLabel] is false).
class PaymentTypeBadge extends StatelessWidget {
  final String paymentType;
  final String? amountText;
  final double fontSize;
  final bool showDropdownIcon;
  final bool showLabel;

  const PaymentTypeBadge({
    super.key,
    required this.paymentType,
    this.amountText,
    this.fontSize = 11,
    this.showDropdownIcon = false,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = PaymentType.normalize(paymentType);
    final color = PaymentType.color(normalized);
    final label = PaymentType.label(normalized);
    final text = !showLabel
        ? (amountText ?? '')
        : (amountText != null ? '$label: $amountText' : label);

    final compact = fontSize <= 10.5;
    final badge = Container(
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
          Icon(PaymentType.icon(normalized), size: fontSize + 2, color: color),
          if (text.isNotEmpty) ...[
            SizedBox(width: compact ? 3 : 5),
            Text(
              text,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          if (showDropdownIcon) ...[
            const SizedBox(width: 1),
            Icon(Icons.arrow_drop_down_rounded, size: fontSize + 3, color: color),
          ],
        ],
      ),
    );

    if (!showLabel) {
      return Tooltip(message: label, child: badge);
    }
    return badge;
  }
}

/// Single-row payment-type breakdown displaying icon + formatted amount per type.
class PaymentBreakdownRow extends StatelessWidget {
  final Map<String, int> totalsMinor;
  final double fontSize;

  const PaymentBreakdownRow({
    super.key,
    required this.totalsMinor,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < PaymentType.all.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              PaymentTypeBadge(
                paymentType: PaymentType.all[i],
                amountText: FormatNumber.fromMinorUnits(totalsMinor[PaymentType.all[i]] ?? 0),
                fontSize: fontSize,
                showLabel: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
