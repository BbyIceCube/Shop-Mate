import 'package:flutter/material.dart';

/// App color and styling constants supporting Dark (default) and Light themes.
class AppColors {
  AppColors._();

  static bool isLightMode = false;

  // Canvas / Surface (traditional flat palette)
  static Color get surface =>
      isLightMode ? const Color(0xFFF5F5F5) : const Color(0xFF121212);

  // Elevated card / panel surfaces
  static Color get card =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF1E1E1E);

  // Secondary chip / icon-button surfaces
  static Color get headerChipSurface =>
      isLightMode ? const Color(0xFFEEEEEE) : const Color(0xFF2A2A2A);

  // Brand / Semantic accents (classic utility blue & muted status tones)
  static Color get brand =>
      isLightMode ? const Color(0xFF1976D2) : const Color(0xFF4A90E2);
  static Color get brandDark =>
      isLightMode ? const Color(0xFF1565C0) : const Color(0xFF2563EB);
  static Color get iosRed =>
      isLightMode ? const Color(0xFFD32F2F) : const Color(0xFFC62828);

  // Keypad button backgrounds and foregrounds
  // 1. Number keys (0-9, 00, .)
  static Color get numKey =>
      isLightMode ? const Color(0xFFFFFFFF) : const Color(0xFF26292E);
  static Color get numKeyText =>
      isLightMode ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6);

  // 2. Operator keys (÷, ×, -, +)
  static Color get opKey =>
      isLightMode ? const Color(0xFFE8F0FE) : const Color(0xFF293548);
  static Color get opKeyText =>
      isLightMode ? const Color(0xFF1967D2) : const Color(0xFF8AB4F8);

  // 3. Clear / Delete keys (C, %, DEL)
  static Color get actionKey =>
      isLightMode ? const Color(0xFFE5E7EB) : const Color(0xFF343840);
  static Color get actionKeyText =>
      isLightMode ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

  // 4. Memory keys (M+, M-)
  static Color get memoryKey =>
      isLightMode ? const Color(0xFFF3F4F6) : const Color(0xFF22252A);
  static Color get memoryKeyText =>
      isLightMode ? const Color(0xFF1976D2) : const Color(0xFF90CAF9);

  // 5. Accent highlights (saved banner, change text, daily totals)
  static Color get saveKey =>
      isLightMode ? const Color(0xFF2E7D32) : const Color(0xFF66BB6A);

  // 6. Equals key (=)
  static Color get equalsKey =>
      isLightMode ? const Color(0xFF1976D2) : const Color(0xFF2563EB);
  static const Color equalsKeyText = Color(0xFFFFFFFF);

  // Display & content texts
  static Color get textExpression =>
      isLightMode ? const Color(0xFF616161) : const Color(0xFF9E9E9E);
  static Color get textResult =>
      isLightMode ? const Color(0xFF111827) : const Color(0xFFF5F5F5);
  static Color get textMuted =>
      isLightMode ? const Color(0xFF757575) : const Color(0xFF9E9E9E);

  // Memory badge
  static Color get memoryPill =>
      isLightMode ? const Color(0xFFE8F0FE) : const Color(0xFF1E293B);
  static Color get memoryPillText =>
      isLightMode ? const Color(0xFF1967D2) : const Color(0xFF93C5FD);

  // Outlines & dividers
  static Color get border =>
      isLightMode ? const Color(0xFFE0E0E0) : const Color(0xFF2C2F36);
  static Color get keypadKeyBorder =>
      isLightMode ? const Color(0xFFD1D5DB) : const Color(0xFF343840);
}
