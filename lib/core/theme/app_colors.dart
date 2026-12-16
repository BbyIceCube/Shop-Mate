import 'package:flutter/material.dart';

/// App color and styling constants using a Swiss Minimalist ledger palette
/// with one primary focal accent (`brand` / `equalsKey`) across Dark and Light modes.
class AppColors {
  AppColors._();

  static bool isLightMode = false;

  // Canvas / Surface (calm monochromatic base)
  static Color get surface =>
      isLightMode ? const Color(0xFFF7F8FA) : const Color(0xFF0F1013);

  // Elevated card / panel surfaces
  static Color get card =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF1E1E1E);

  // Secondary chip / icon-badge surfaces
  static Color get headerChipSurface =>
      isLightMode ? const Color(0xFFECEEF2) : const Color(0xFF26282E);

  // Single Primary Focal Accent (hero hook for '=', active controls, interactive links)
  static Color get brand =>
      isLightMode ? const Color(0xFF1D4ED8) : const Color(0xFF3B82F6);
  static Color get brandDark =>
      isLightMode ? const Color(0xFF1E40AF) : const Color(0xFF2563EB);

  // Semantic accents (used sparingly for money Change / Live vs Short / Destructive text)
  static Color get saveKey =>
      isLightMode ? const Color(0xFF15803D) : const Color(0xFF22C55E);
  static Color get iosRed =>
      isLightMode ? const Color(0xFFDC2626) : const Color(0xFFF87171);

  // Keypad button backgrounds and foregrounds (monochromatic hierarchy)
  // 1. Number keys (0-9, 00, .)
  static Color get numKey =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF1C1E23);
  static Color get numKeyText =>
      isLightMode ? const Color(0xFF09090B) : const Color(0xFFFAFAFA);

  // 2. Operator keys (÷, ×, -, +)
  static Color get opKey =>
      isLightMode ? const Color(0xFFF1F3F6) : const Color(0xFF272A31);
  static Color get opKeyText =>
      isLightMode ? const Color(0xFF111827) : const Color(0xFFE4E4E7);

  // 3. Utility / Clear / Delete keys (AC, C, %, DEL)
  static Color get actionKey =>
      isLightMode ? const Color(0xFFE9ECEF) : const Color(0xFF22242A);
  static Color get actionKeyText =>
      isLightMode ? const Color(0xFF27272A) : const Color(0xFFD4D4D8);

  // 4. Memory keys (M+, M-)
  static Color get memoryKey =>
      isLightMode ? const Color(0xFFF4F5F7) : const Color(0xFF191B20);
  static Color get memoryKeyText =>
      isLightMode ? const Color(0xFF3F3F46) : const Color(0xFFA1A1AA);

  // 5. Equals key (=) — sole high-contrast focal hook on the keypad
  static Color get equalsKey =>
      isLightMode ? const Color(0xFF1D4ED8) : const Color(0xFF2563EB);
  static const Color equalsKeyText = Color(0xFFFFFFFF);

  // Display & content texts (WCAG AA >=4.5:1 compliant)
  static Color get textExpression =>
      isLightMode ? const Color(0xFF52525B) : const Color(0xFFA1A1AA);
  static Color get textResult =>
      isLightMode ? const Color(0xFF09090B) : const Color(0xFFFAFAFA);
  static Color get textMuted =>
      isLightMode ? const Color(0xFF6B7280) : const Color(0xFF8E939E);

  // Memory badge
  static Color get memoryPill =>
      isLightMode ? const Color(0xFFEFF6FF) : const Color(0xFF172554);
  static Color get memoryPillText =>
      isLightMode ? const Color(0xFF1D4ED8) : const Color(0xFF93C5FD);

  // Outlines & Swiss hairline dividers
  static Color get border =>
      isLightMode ? const Color(0xFFE4E4E7) : const Color(0xFF2B2E36);
  static Color get keypadKeyBorder =>
      isLightMode ? const Color(0xFFD4D4D8) : const Color(0xFF2D3039);
}
