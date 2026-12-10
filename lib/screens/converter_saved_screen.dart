import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/unit_converter_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import '../utils/unit_definitions.dart';
import 'converter_detail_screen.dart';

/// Screen displaying saved favorite conversion pairs and recent conversion history.
class ConverterSavedScreen extends StatelessWidget {
  final int initialTab;

  const ConverterSavedScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final provider = context.watch<UnitConverterProvider>();

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          elevation: 0,
          title: Text(
            'Saved & History',
            style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold, fontSize: 19),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textResult),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            if (provider.history.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.iosRed),
                tooltip: 'Clear All Conversion History',
                onPressed: () => _confirmClearHistory(context, provider),
              ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.brand,
            labelColor: AppColors.brand,
            unselectedLabelColor: AppColors.textExpression,
            tabs: const [
              Tab(icon: Icon(Icons.star_rounded, size: 18), text: 'Favorites'),
              Tab(icon: Icon(Icons.history_rounded, size: 18), text: 'History'),
            ],
          ),
        ),
        body: Container(
          decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
          child: TabBarView(
            children: [
              _buildFavoritesTab(context, provider),
              _buildHistoryTab(context, provider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFavoritesTab(BuildContext context, UnitConverterProvider provider) {
    if (provider.favorites.isEmpty) {
      return Center(
        child: Text(
          'No favorite conversions yet.\nTap the ★ icon inside any converter.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.5),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: provider.favorites.length,
          itemBuilder: (context, index) {
            final fav = provider.favorites[index];
            final cat = UnitDefinitions.categoryFromName(fav.category);

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.highlightBorder),
              ),
              child: ListTile(
                leading: Icon(cat?.icon ?? Icons.star_rounded, color: AppColors.brand),
                title: Text(
                  '${fav.fromUnit} → ${fav.toUnit}',
                  style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  cat != null ? AppStrings.categoryName(cat.id, cat.name) : fav.category,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.iosRed, size: 20),
                  onPressed: () => provider.removeFavorite(fav),
                ),
                onTap: () {
                  if (cat != null) {
                    provider.selectCategory(cat.id, fromId: fav.fromUnit, toId: fav.toUnit);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const ConverterDetailScreen()),
                    );
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context, UnitConverterProvider provider) {
    if (provider.history.isEmpty) {
      return Center(
        child: Text(
          'No conversion history yet.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: provider.history.length,
          itemBuilder: (context, index) {
            final item = provider.history[index];
            final cat = UnitDefinitions.categoryFromName(item.category);
            final timeStr = DateFormat('d MMM, h:mm a').format(item.createdAt);

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.highlightBorder),
              ),
              child: ListTile(
                leading: Icon(cat?.icon ?? Icons.history_rounded, color: AppColors.brand),
                title: Text(
                  '${item.inputValue} ${item.fromUnit} = ${item.result} ${item.toUnit}',
                  style: TextStyle(
                    color: AppColors.textResult,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  '${cat != null ? AppStrings.categoryName(cat.id, cat.name) : item.category} • $timeStr',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.iosRed, size: 20),
                  onPressed: () {
                    if (item.id != null) {
                      provider.deleteHistoryItem(item.id!);
                    }
                  },
                ),
                onTap: () {
                  if (cat != null) {
                    provider.selectCategory(cat.id, fromId: item.fromUnit, toId: item.toUnit);
                    provider.updateInput(item.inputValue.toString());
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const ConverterDetailScreen()),
                    );
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }

  void _confirmClearHistory(BuildContext context, UnitConverterProvider provider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          'Clear Conversion History?',
          style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'This will permanently remove all saved unit conversion history.',
          style: TextStyle(color: AppColors.textExpression),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.brand)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.iosRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.clearAllHistory();
            },
            child: const Text('CLEAR ALL'),
          ),
        ],
      ),
    );
  }
}
