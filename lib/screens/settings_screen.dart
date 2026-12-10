import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

/// App settings page housing appearance / theme and language preferences.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final languageProvider = context.watch<LanguageProvider>();
    final isLight = themeProvider.isLightMode;
    final isMyanmar = languageProvider.isMyanmar;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        title: Text(
          "Settings",
          style: TextStyle(
            color: AppColors.textResult,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textResult),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  title: Text(
                    "Theme",
                    style: TextStyle(
                      color: AppColors.textResult,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: _ThemePillSwitch(
                    key: const Key('settings_theme_toggle'),
                    isLight: isLight,
                    onToggle: () => themeProvider.toggleTheme(),
                  ),
                  onTap: () => themeProvider.toggleTheme(),
                ),
                Divider(height: 1, color: AppColors.border),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  title: Text(
                    "Language",
                    style: TextStyle(
                      color: AppColors.textResult,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: _LanguagePillSwitch(
                    key: const Key('settings_language_toggle'),
                    isMyanmar: isMyanmar,
                    onToggle: () => languageProvider.toggleLanguage(),
                  ),
                  onTap: () => languageProvider.toggleLanguage(),
                ),
                Divider(height: 1, color: AppColors.border),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped theme switch: thumb on the left for Light theme, right for Dark theme.
class _ThemePillSwitch extends StatelessWidget {
  final bool isLight;
  final VoidCallback onToggle;

  const _ThemePillSwitch({
    super.key,
    required this.isLight,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: isLight ? 'Light theme' : 'Dark theme',
      button: true,
      child: GestureDetector(
        onTap: onToggle,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 64,
          height: 34,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: isLight ? AppColors.brand.withAlpha(36) : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isLight ? AppColors.brand.withAlpha(160) : AppColors.border,
              width: 1.2,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Icon(
                      Icons.light_mode_rounded,
                      size: 13,
                      color: AppColors.textMuted.withAlpha(isLight ? 0 : 140),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: Icon(
                      Icons.dark_mode_rounded,
                      size: 13,
                      color: AppColors.textMuted.withAlpha(isLight ? 140 : 0),
                    ),
                  ),
                ],
              ),
              AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: isLight ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  key: const Key('settings_theme_thumb'),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLight ? AppColors.brand : AppColors.cardTop,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadowColorLight,
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Icon(
                    isLight ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    size: 15,
                    color: isLight ? Colors.white : AppColors.brand,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped language switch UI (`Eng` on the left, `မြန်မာ` on the right).
class _LanguagePillSwitch extends StatelessWidget {
  final bool isMyanmar;
  final VoidCallback onToggle;

  const _LanguagePillSwitch({
    super.key,
    required this.isMyanmar,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    const double totalWidth = 118;
    const double padding = 3;
    const double thumbWidth = (totalWidth - padding * 2) / 2;

    return Semantics(
      label: isMyanmar ? 'မြန်မာ' : 'Eng',
      button: true,
      child: GestureDetector(
        onTap: onToggle,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: totalWidth,
          height: 34,
          padding: const EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.border,
              width: 1.2,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: isMyanmar ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  key: const Key('settings_language_thumb'),
                  width: thumbWidth,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadowColorLight,
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        "Eng",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: !isMyanmar ? FontWeight.bold : FontWeight.w500,
                          color: !isMyanmar ? Colors.white : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        "မြန်မာ",
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isMyanmar ? FontWeight.bold : FontWeight.w500,
                          color: isMyanmar ? Colors.white : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
