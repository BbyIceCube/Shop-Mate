import 'package:flutter/material.dart';
import '../models/history_model.dart';
import '../utils/constants.dart';

/// Displays the 3 most recently saved bills in a compact vertical stack (matching UI wireframe).
/// Tapping any row immediately restores it into the active calculator.
class SavedResultsBar extends StatelessWidget {
  final List<HistoryModel> recentSaved;
  final ValueChanged<HistoryModel> onRestore;

  const SavedResultsBar({
    super.key,
    required this.recentSaved,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    if (recentSaved.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            "Saved Results",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "No saved bills yet",
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Saved Results",
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        ...recentSaved.take(3).map((item) {
          return Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Material(
              color: AppColors.savedChipSurface,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: () => onRestore(item),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 7.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          "${item.expression} ",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textExpression,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      Text(
                        "= ${item.result}",
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textResult,
                        ),
                        maxLines: 1,
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.replay_rounded,
                        size: 12,
                        color: AppColors.brand,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
