import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/route_transitions.dart';
import '../../../converter/presentation/screens/unit_converter_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../screens/standard_calculator_screen.dart';

/// Navigation drawer for Shop Mate modes, Unit Converter, and Settings.
class ShopMateDrawer extends StatelessWidget {
  const ShopMateDrawer({super.key});

  void _openRoute(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(
      context,
      buildSlideFadeRoute(
        screen,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        beginOffsetX: 0.06,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Shop Mate",
                    style: TextStyle(
                      color: AppColors.textResult,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Offline Cashier Utility",
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.calculate_outlined, color: AppColors.textExpression),
              title: Text(
                "ShopMate Calculator",
                style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: Icon(Icons.calculate, color: AppColors.textExpression),
              title: Text(
                "Calculator",
                style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w500),
              ),
              onTap: () => _openRoute(context, const StandardCalculatorScreen()),
            ),
            ListTile(
              leading: Icon(Icons.swap_horiz, color: AppColors.textExpression),
              title: Text(
                "Unit converter",
                style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w500),
              ),
              onTap: () => _openRoute(context, const UnitConverterScreen()),
            ),
            const Spacer(),
            Divider(height: 1, color: AppColors.border),
            ListTile(
              key: const Key('drawer_settings_tile'),
              leading: Icon(Icons.settings_outlined, color: AppColors.textExpression),
              title: Text(
                "Settings",
                style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w500),
              ),
              onTap: () => _openRoute(context, const SettingsScreen()),
            ),
            Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2.0),
                    child: Icon(Icons.info_outline, color: AppColors.textMuted, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Shop Mate : Quick bill calculator for small shops. Ask, share, and help each other!",
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
