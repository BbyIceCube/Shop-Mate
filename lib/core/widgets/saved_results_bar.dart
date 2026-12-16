import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/history/domain/history_model.dart';
import '../../features/settings/presentation/providers/language_provider.dart';
import '../config/app_strings.dart';
import '../theme/app_colors.dart';

/// Displays saved bills filling available space above the expression divider
/// (newest at bottom, older entries scrollable above). Tapping any line restores it.
class SavedResultsBar extends StatefulWidget {
  final List<HistoryModel> recentSaved;
  final ValueChanged<HistoryModel> onRestore;
  final bool fillAvailableHeight;
  final String emptyText;

  const SavedResultsBar({
    super.key,
    required this.recentSaved,
    required this.onRestore,
    this.fillAvailableHeight = false,
    this.emptyText = "No saved bills yet",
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
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.emptyText,
                style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final cappedItems = widget.recentSaved.take(5).toList();
    final orderedItems = cappedItems.reversed.toList();
    final scaledLineTextHeight = MediaQuery.textScalerOf(context).scale(14.5 * 1.15);
    final rowHeight = scaledLineTextHeight + 4.0;
    const strut = StrutStyle(fontSize: 14.5, height: 1.15, forceStrutHeight: true);

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBounded = widget.fillAvailableHeight && constraints.hasBoundedHeight;
        final headerHeight = MediaQuery.textScalerOf(context).scale(11.0 * 1.25) + 2.5;
        final availableListHeight = hasBounded
            ? (constraints.maxHeight - headerHeight).clamp(0.0, double.infinity)
            : rowHeight * 4;
        final totalContentHeight = cappedItems.length * rowHeight;
        final overflows = totalContentHeight > availableListHeight;
        final visibleCapacity = (availableListHeight / rowHeight).floor();
        final showThumb = cappedItems.length > (visibleCapacity > 0 ? visibleCapacity : 3);

        if (!overflows && _scrollController.hasClients && _scrollController.offset != 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scrollController.hasClients && _scrollController.offset != 0) {
              _scrollController.jumpTo(0);
            }
          });
        }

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
                  padding: const EdgeInsets.only(top: 1),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => widget.onRestore(item),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 2.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                "${item.expression} ",
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.15,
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
                                fontSize: 14.5,
                                height: 1.15,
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

        if (hasBounded && constraints.maxHeight < headerHeight) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: hasBounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Text(
              AppStrings.savedResults,
              style: TextStyle(
                fontSize: 11,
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
