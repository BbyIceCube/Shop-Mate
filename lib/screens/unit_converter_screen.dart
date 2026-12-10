import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/unit_model.dart';
import '../providers/language_provider.dart';
import '../providers/unit_converter_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import '../utils/unit_definitions.dart';
import 'converter_detail_screen.dart';
import 'converter_saved_screen.dart';
import 'custom_units_screen.dart';

/// Home screen for the shopkeeper Unit Converter:
/// - Search across categories and units
/// - Quick conversion shortcuts (kg ↔ g, dozen ↔ pcs, box ↔ pcs, etc.)
/// - Saved favorites shortcut
/// - Responsive category grid
class UnitConverterScreen extends StatefulWidget {
  const UnitConverterScreen({super.key});

  @override
  State<UnitConverterScreen> createState() => _UnitConverterScreenState();
}

class _UnitConverterScreenState extends State<UnitConverterScreen> {
  String _searchQuery = '';
  bool _showOther = false;

  static const Set<UnitCategoryId> _mainCategoryIds = {
    UnitCategoryId.weight,
    UnitCategoryId.currency,
    UnitCategoryId.volume,
    UnitCategoryId.length,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<UnitConverterProvider>().initialize();
      }
    });
  }

  void _openConverter(
    BuildContext context,
    UnitCategoryId category, {
    String? fromId,
    String? toId,
  }) {
    context.read<UnitConverterProvider>().selectCategory(
          category,
          fromId: fromId,
          toId: toId,
        );
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const ConverterDetailScreen(),
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    final provider = context.watch<UnitConverterProvider>();
    final query = _searchQuery.trim().toLowerCase();

    final matchingCategories = UnitDefinitions.categories.where((cat) {
      if (query.isEmpty) return true;
      final myCatName = AppStrings.myanmarCategoryNameOrNull(cat.id);
      if (cat.name.toLowerCase().contains(query) ||
          (myCatName?.toLowerCase().contains(query) ?? false) ||
          cat.subtitle.toLowerCase().contains(query)) {
        return true;
      }
      final units = UnitDefinitions.standardUnits[cat.id] ?? const [];
      return units.any(
        (u) =>
            u.name.toLowerCase().contains(query) ||
            (AppStrings.myanmarUnitNameOrNull(u.id)?.toLowerCase().contains(query) ?? false) ||
            u.symbol.toLowerCase().contains(query),
      );
    }).toList();

    final mainCategories = matchingCategories
        .where((c) => _mainCategoryIds.contains(c.id))
        .toList();
    final otherCategories = matchingCategories
        .where((c) => !_mainCategoryIds.contains(c.id))
        .toList();
    final visibleCategories = query.isNotEmpty ? matchingCategories : mainCategories;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Text(
          'Unit Converter',
          style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_rounded, color: AppColors.brand),
            tooltip: 'Favorites & History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConverterSavedScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.tune_rounded, color: AppColors.textResult),
            tooltip: 'Custom Units & Packaging',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CustomUnitsScreen()),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                // Search Bar (finds categories & units)
                TextField(
                  style: TextStyle(color: AppColors.textResult),
                  decoration: InputDecoration(
                    hintText: 'Search units (kg, USD, box...)',
                    hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brand),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded, color: AppColors.textMuted),
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),

                if (query.isEmpty) ...[
                  const SizedBox(height: 16),
                  // Quick Conversions Strip
                  Text(
                    'Quick Pairs',
                    style: TextStyle(
                      color: AppColors.textExpression,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: UnitDefinitions.quickPairs.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final pair = UnitDefinitions.quickPairs[index];
                        return ActionChip(
                          backgroundColor: AppColors.card,
                          side: BorderSide(color: AppColors.brand.withAlpha(90)),
                          label: Text(
                            pair.label,
                            style: TextStyle(
                              color: AppColors.textResult,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () => _openConverter(
                            context,
                            pair.category,
                            fromId: pair.fromUnitId,
                            toId: pair.toUnitId,
                          ),
                        );
                      },
                    ),
                  ),

                  // Favorites Strip
                  if (provider.favorites.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Favorites',
                          style: TextStyle(
                            color: AppColors.textExpression,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ConverterSavedScreen()),
                          ),
                          child: const Text(
                            'Manage',
                            style: TextStyle(
                              color: AppColors.brand,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: provider.favorites.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final fav = provider.favorites[index];
                          final cat = UnitDefinitions.categoryFromName(fav.category);
                          return ActionChip(
                            backgroundColor: AppColors.memoryPill,
                            side: BorderSide(color: AppColors.brand.withAlpha(110)),
                            avatar: const Icon(Icons.star_rounded, color: AppColors.brand, size: 15),
                            label: Text(
                              '${fav.fromUnit} → ${fav.toUnit}',
                              style: const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () {
                              if (cat != null) {
                                _openConverter(
                                  context,
                                  cat.id,
                                  fromId: fav.fromUnit,
                                  toId: fav.toUnit,
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 16),
                Text(
                  AppStrings.categories,
                  style: TextStyle(
                    color: AppColors.textExpression,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),

                // Responsive Category Grid (4 main categories when not searching; all matches when searching)
                _buildCategoryGrid(visibleCategories),

                if (query.isEmpty && otherCategories.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  // "Other" button to expand remaining categories
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.cardGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _showOther ? AppColors.brand.withAlpha(110) : AppColors.highlightBorder,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _showOther = !_showOther),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.brand.withAlpha(28),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.brand.withAlpha(70)),
                                ),
                                child: const Icon(Icons.apps_rounded, color: AppColors.brand, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  AppStrings.other,
                                  style: TextStyle(
                                    color: AppColors.textResult,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                '${otherCategories.length} more',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 6),
                              AnimatedRotation(
                                turns: _showOther ? 0.5 : 0.0,
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textExpression,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _showOther
                        ? Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: _buildCategoryGrid(otherCategories),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(List<UnitCategory> categories) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 580 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemBuilder: (context, index) {
            final cat = categories[index];
            return Container(
              decoration: BoxDecoration(
                gradient: AppColors.cardGradient,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: cat.isShopkeeperPriority
                      ? AppColors.brand.withAlpha(70)
                      : AppColors.highlightBorder,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowColorLight,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openConverter(context, cat.id),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.brand.withAlpha(28),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.brand.withAlpha(70)),
                              ),
                              child: Icon(cat.icon, color: AppColors.brand, size: 18),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.categoryName(cat.id, cat.name),
                              style: TextStyle(
                                color: AppColors.textResult,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              cat.subtitle,
                              style: TextStyle(
                                color: AppColors.textExpression,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
