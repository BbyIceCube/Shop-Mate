import 'package:flutter/material.dart';
import 'features/calculator/presentation/screens/calculator_screen.dart';
import 'features/calculator/presentation/screens/standard_calculator_screen.dart';
import 'features/calculator/presentation/widgets/app_drawer.dart';
import 'features/converter/presentation/screens/unit_converter_screen.dart';

/// Top-level pages switched directly via the navigation drawer.
enum AppPage {
  shopMateCalculator,
  standardCalculator,
  unitConverter,
}

/// Root shell that switches between top-level drawer pages without pushing routes.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppPage _currentPage = AppPage.shopMateCalculator;

  void _selectPage(AppPage page) {
    if (_currentPage == page) return;
    setState(() => _currentPage = page);
  }

  @override
  Widget build(BuildContext context) {
    final drawer = ShopMateDrawer(
      currentPage: _currentPage,
      onSelectPage: _selectPage,
    );

    final Widget page = switch (_currentPage) {
      AppPage.shopMateCalculator => CalculatorScreen(
          key: const ValueKey(AppPage.shopMateCalculator),
          drawer: drawer,
        ),
      AppPage.standardCalculator => StandardCalculatorScreen(
          key: const ValueKey(AppPage.standardCalculator),
          drawer: drawer,
        ),
      AppPage.unitConverter => UnitConverterScreen(
          key: const ValueKey(AppPage.unitConverter),
          drawer: drawer,
        ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.018),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: page,
    );
  }
}
