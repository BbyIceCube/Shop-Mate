import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/history_model.dart';
import '../providers/language_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';

/// Displays saved bills filling available space above the expression divider
/// (newest at bottom, older entries scrollable above). Tapping any line restores it.
class SavedResultsBar extends StatefulWidget {
  final List<HistoryModel> recentSaved;
  final ValueChanged<HistoryModel> onRestore;
  final bool fillAvailableHeight;

  const SavedResultsBar({
    super.key,
    required this.recentSaved,
    required this.onRestore,
    this.fillAvailableHeight = false,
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
    context.watch<LanguageProvider>();
    if (widget.recentSaved.isEmpty) {
      return Align(
        alignment: Alignment.topRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topRight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.savedResults,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "No saved bills yet",
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final orderedItems = widget.recentSaved.reversed.toList();
    final scaledLineTextHeight = MediaQuery.textScalerOf(context).scale(12.0 * 1.25);
    final rowHeight = scaledLineTextHeight + 6.0;
    const strut = StrutStyle(fontSize: 12, height: 1.25, forceStrutHeight: true);

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBounded = widget.fillAvailableHeight && constraints.hasBoundedHeight;
        final headerHeight = MediaQuery.textScalerOf(context).scale(10.0 * 1.3) + 4.0;
        final availableListHeight = hasBounded
            ? (constraints.maxHeight - headerHeight).clamp(0.0, double.infinity)
            : rowHeight * 4;
        final totalContentHeight = widget.recentSaved.length * rowHeight;
        final overflows = totalContentHeight > availableListHeight;
        final visibleCapacity = (availableListHeight / rowHeight).floor();
        final showThumb = widget.recentSaved.length > (visibleCapacity > 0 ? visibleCapacity : 3);

        final scrollable = Scrollbar(
          controller: _scrollController,
          thumbVisibility: showThumb,
          thickness: 3,
          radius: const Radius.circular(4),
          child: SingleChildScrollView(
            key: const Key('saved_results_scroll'),
            controller: _scrollController,
            reverse: overflows,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(right: showThumb ? 7.0 : 0.0),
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
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: hasBounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Text(
              AppStrings.savedResults,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 2),
            if (hasBounded)
              Expanded(
                child: Align(
                  key: const Key('saved_results_viewport'),
                  alignment: Alignment.topRight,
                  child: scrollable,
                ),
              )
            else
              ConstrainedBox(
                key: const Key('saved_results_viewport'),
                constraints: BoxConstraints(maxHeight: availableListHeight),
                child: scrollable,
              ),
          ],
        );
      },
    );
  }
}
