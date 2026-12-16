import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_strings.dart';
import 'core/theme/app_colors.dart';
import 'features/calculator/presentation/providers/calculator_provider.dart';
import 'features/calculator/presentation/providers/standard_calculator_provider.dart';
import 'features/calculator/presentation/screens/calculator_screen.dart';
import 'features/converter/presentation/providers/unit_converter_provider.dart';
import 'features/history/presentation/providers/history_provider.dart';
import 'features/settings/presentation/providers/language_provider.dart';
import 'features/settings/presentation/providers/theme_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopCalculatorApp());
}

class ShopCalculatorApp extends StatelessWidget {
  const ShopCalculatorApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    AppColors.isLightMode = isLight;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: AppColors.surface,
      colorScheme: (isLight ? const ColorScheme.light() : const ColorScheme.dark()).copyWith(
        primary: AppColors.brand,
        surface: AppColors.surface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.textResult,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
        titleTextStyle: TextStyle(
          color: AppColors.textResult,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: AppColors.textResult),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.border),
        ),
        titleTextStyle: TextStyle(
          color: AppColors.textResult,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: TextStyle(color: AppColors.textExpression, fontSize: 14),
      ),
      fontFamily: 'Roboto',
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => CalculatorProvider()),
        ChangeNotifierProvider(create: (_) => StandardCalculatorProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => UnitConverterProvider()),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, _) {
          AppColors.isLightMode = themeProvider.isLightMode;
          AppStrings.isMyanmar = languageProvider.isMyanmar;
          final brightness = themeProvider.isLightMode ? Brightness.light : Brightness.dark;
          return MaterialApp(
            title: 'Shop Mate',
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(brightness),
            home: const CalculatorScreen(),
          );
        },
      ),
    );
  }
}
