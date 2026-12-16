import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Floating centered toast pill displaying calculator save confirmations or warnings.
class CalculatorFeedbackOverlay extends StatelessWidget {
  final String? message;
  final bool isWarning;
  final bool animated;

  const CalculatorFeedbackOverlay({
    super.key,
    required this.message,
    required this.isWarning,
    this.animated = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!animated) {
      if (message == null) return const SizedBox.shrink();
      return Positioned.fill(
        child: IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isWarning ? AppColors.iosRed : AppColors.saveKey,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                message!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: anim, child: child),
            ),
            child: message != null
                ? Container(
                    key: ValueKey('$isWarning:$message'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isWarning ? AppColors.iosRed : AppColors.saveKey,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isWarning) ...[
                          const Icon(
                            Icons.warning_amber,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            message!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('no_feedback')),
          ),
        ),
      ),
    );
  }
}
