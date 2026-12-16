import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/unit_converter_provider.dart';

/// Blurs the Currency page on first install when no cached data exists yet,
/// prompting the user to turn on internet and retry.
class CurrencyGateOverlay extends StatelessWidget {
  final bool isCurrency;
  final UnitConverterProvider provider;
  final Widget child;

  const CurrencyGateOverlay({
    super.key,
    required this.isCurrency,
    required this.provider,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!isCurrency || provider.currencyRates != null) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        AbsorbPointer(child: child),
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                color: AppColors.surface.withAlpha(140),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Material(
                color: AppColors.card,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: provider.isCurrencyLoading
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.brand),
                            const SizedBox(height: 14),
                            Text(
                              'Loading exchange rates...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off_rounded, color: AppColors.brand, size: 32),
                            const SizedBox(height: 12),
                            Text(
                              'Turn on internet first',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () => provider.refreshCurrencyRates(forceRefresh: true),
                              icon: Icon(Icons.refresh, size: 18, color: AppColors.brand),
                              label: Text(
                                'Retry',
                                style: TextStyle(
                                  color: AppColors.brand,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: AppColors.brand),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
