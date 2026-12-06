import 'package:flutter/material.dart';

/// App color and styling constants supporting Dark (default) and Light themes.
class AppColors {
  AppColors._();

  static bool isLightMode = false;

  // Canvas / Surface
  static Color get surface =>
      isLightMode ? const Color(0xFFF3F5FA) : const Color(0xFF07080B);
  static Color get surfaceBottom =>
      isLightMode ? const Color(0xFFE6EAF3) : const Color(0xFF10131A);

  // Elevated card surfaces
  static Color get card =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF171920);
  static Color get cardTop =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF1E212B);
  static Color get cardBottom =>
      isLightMode ? const Color(0xFFF6F8FC) : const Color(0xFF13151B);

  // Secondary chip / icon-button surfaces
  static Color get headerChipSurface =>
      isLightMode ? const Color(0xFFEDF0F7) : const Color(0xFF252834);
  static Color get savedChipSurface =>
      isLightMode ? const Color(0xFFF3F5FA) : const Color(0xFF21242E);

  // Brand / Semantic accents
  static const Color brand = Color(0xFFFF9F0A);
  static const Color brandDark = Color(0xFFD97706);
  static const Color iosRed = Color(0xFFFF453A);

  // Keypad button backgrounds and foregrounds
  // 1. Number keys (0-9, 00, .)
  static Color get numKey =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF2B2E38);
  static Color get numKeyText =>
      isLightMode ? const Color(0xFF111827) : const Color(0xFFFFFFFF);

  // 2. Operator keys (÷, ×, -, +)
  static const Color opKey = Color(0xFFFF9F0A);
  static const Color opKeyText = Color(0xFFFFFFFF);

  // 3. Clear / Delete keys (C, DEL)
  static Color get actionKey =>
      isLightMode ? const Color(0xFFDCE2EE) : const Color(0xFFB4B8C2);
  static const Color actionKeyText = Color(0xFF0A0B0E);

  // 4. Memory keys (M+, M-)
  static Color get memoryKey =>
      isLightMode ? const Color(0xFFF1F4FA) : const Color(0xFF22252E);
  static Color get memoryKeyText =>
      isLightMode ? const Color(0xFFD97706) : const Color(0xFFFF9F0A);

  // 5. Save key (SAVE)
  static Color get saveKey =>
      isLightMode ? const Color(0xFF16A34A) : const Color(0xFF30D158);
  static const Color saveKeyText = Color(0xFFFFFFFF);

  // 6. Equals key (=)
  static const Color equalsKey = Color(0xFFFF9F0A);
  static const Color equalsKeyText = Color(0xFFFFFFFF);

  // Display & content texts
  static Color get textExpression =>
      isLightMode ? const Color(0xFF4B5563) : const Color(0xFF9CA3B2);
  static Color get textResult =>
      isLightMode ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  static Color get textMuted =>
      isLightMode ? const Color(0xFF6B7280) : const Color(0xFF6B7280);

  // Memory badge
  static Color get memoryPill =>
      isLightMode ? const Color(0xFFFFF3E0) : const Color(0xFF2A2216);
  static Color get memoryPillText =>
      isLightMode ? const Color(0xFFD97706) : const Color(0xFFFF9F0A);

  // Card outlines, dividers & shadows
  static Color get border =>
      isLightMode ? const Color(0xFFD5DCE8) : const Color(0xFF2A2E39);
  static Color get highlightBorder =>
      isLightMode ? const Color(0xFFE0E6F0) : const Color(0x18FFFFFF);
  static Color get shadowColor =>
      isLightMode ? const Color(0x1A0F172A) : Colors.black54;
  static Color get shadowColorLight =>
      isLightMode ? const Color(0x120F172A) : Colors.black38;

  static LinearGradient get cardGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cardTop, cardBottom],
      );

  static LinearGradient get displayGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isLightMode
            ? const [Color(0xFFFFFFFF), Color(0xFFF3F6FC)]
            : const [Color(0xFF1D202A), Color(0xFF12141A)],
      );

  static LinearGradient get floatingPanelGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isLightMode
            ? const [Color(0xF5FFFFFF), Color(0xF5F1F4FA)]
            : const [Color(0xF0252936), Color(0xF0151821)],
      );

  static Color get floatingBorder =>
      isLightMode ? const Color(0xFFD0D7E5) : Colors.white.withAlpha(34);

  static LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [surface, surfaceBottom],
      );
}
