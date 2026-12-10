import 'package:flutter/material.dart';
import '../models/history_model.dart';
import '../utils/constants.dart';

/// Displays the saved bills bar showing 3 visible lines (newest at bottom)
/// with older entries scrollable above when more than 3 saved bills exist.
/// Tapping any line restores that bill.
class SavedResultsBar extends StatefulWidget {
  final List<HistoryModel> recentSaved;
  final ValueChanged<HistoryModel> onRestore;

  const SavedResultsBar({
    super.key,
    required this.recentSaved,
    required this.onRestore,
  });

  @override
  State<SavedResultsBar> createState() => _SavedResultsBarState();
}

class _SavedResultsBarState extends State<SavedResultsBar> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant SavedResultsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final firstChanged = widget.recentSaved.isNotEmpty &&
        (oldWidget.recentSaved.isEmpty ||
            widget.recentSaved.first.id != oldWidget.recentSaved.first.id);
    if (firstChanged && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.recentSaved.isEmpty) {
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

    final hasMoreThanThree = widget.recentSaved.length > 3;
    final orderedItems = widget.recentSaved.reversed.toList();
    final scaledLineTextHeight = MediaQuery.textScalerOf(context).scale(12.0 * 1.25);
    final rowHeight = scaledLineTextHeight + 6.0;
    final maxListHeight = rowHeight * 3;
    const strut = StrutStyle(fontSize: 12, height: 1.25, forceStrutHeight: true);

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
        ConstrainedBox(
          key: const Key('saved_results_viewport'),
          constraints: BoxConstraints(maxHeight: maxListHeight),
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: hasMoreThanThree,
            thickness: 3,
            radius: const Radius.circular(4),
            child: SingleChildScrollView(
              key: const Key('saved_results_scroll'),
              controller: _scrollController,
              reverse: true,
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.only(right: hasMoreThanThree ? 7.0 : 0.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: orderedItems.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => widget.onRestore(item),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  "${item.expression} ",
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.25,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textExpression,
                                  ),
                                  strutStyle: strut,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              Text(
                                "= ${item.result}",
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textResult,
                                ),
                                strutStyle: strut,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
