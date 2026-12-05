import 'package:flutter/material.dart';

/// App color and styling constants tailored for the iPhone Calculator dark theme.
class AppColors {
  AppColors._();

  // Canvas / Surface (Deep obsidian dark with subtle slate depth)
  static const Color surface = Color(0xFF07080B);
  static const Color surfaceBottom = Color(0xFF10131A);
  // Elevated dark card surfaces
  static const Color card = Color(0xFF171920);
  static const Color cardTop = Color(0xFF1E212B);
  static const Color cardBottom = Color(0xFF13151B);
  // Iconic iOS Calculator Vivid Orange
  static const Color brand = Color(0xFFFF9F0A);
  static const Color brandDark = Color(0xFFD97706);
  // iOS Red for danger/reset accent
  static const Color iosRed = Color(0xFFFF453A);

  // Keypad button backgrounds and foregrounds
  // 1. Number keys (0-9, 00, .) -> Sleek charcoal slate keycap with crisp white text
  static const Color numKey = Color(0xFF2B2E38);
  static const Color numKeyText = Color(0xFFFFFFFF);

  // 2. Operator keys (÷, ×, -, +) -> Iconic iPhone Calculator Orange
  static const Color opKey = Color(0xFFFF9F0A);
  static const Color opKeyText = Color(0xFFFFFFFF);

  // 3. Clear / Delete keys (C, DEL) -> Brushed metallic silver-grey with black text
  static const Color actionKey = Color(0xFFB4B8C2);
  static const Color actionKeyText = Color(0xFF0A0B0E);

  // 4. Memory keys (M+, M-) -> Deep graphite utility key with orange accent text
  static const Color memoryKey = Color(0xFF22252E);
  static const Color memoryKeyText = Color(0xFFFF9F0A);

  // 5. Save key (SAVE 💾) -> Vivid Emerald Green
  static const Color saveKey = Color(0xFF30D158);
  static const Color saveKeyText = Color(0xFFFFFFFF);

  // 6. Equals key (=) -> Iconic iPhone Orange
  static const Color equalsKey = Color(0xFFFF9F0A);
  static const Color equalsKeyText = Color(0xFFFFFFFF);

  // Display texts
  static const Color textExpression = Color(0xFF9CA3B2); // Crisp silver-grey
  static const Color textResult = Color(0xFFFFFFFF);     // Pure white bold
  static const Color textMuted = Color(0xFF6B7280);      // Subdued slate

  // Memory badge
  static const Color memoryPill = Color(0xFF2A2216);
  static const Color memoryPillText = Color(0xFFFF9F0A);

  // Card outlines & subtle bevel highlight
  static const Color border = Color(0xFF2A2E39);
  static const Color highlightBorder = Color(0x18FFFFFF);

  /// Subtle dark-glass card gradient used across header, display, keypad, and history cards.
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardTop, cardBottom],
  );

  /// Deep atmospheric dark backdrop gradient.
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surface, surfaceBottom],
  );
}
