import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/calculator_provider.dart';
import 'providers/history_provider.dart';
import 'providers/unit_converter_provider.dart';
import 'screens/calculator_screen.dart';
import 'utils/constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopCalculatorApp());
}

class ShopCalculatorApp extends StatelessWidget {
  const ShopCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CalculatorProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => UnitConverterProvider()),
      ],
      child: MaterialApp(
        title: 'Shop Calculator',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.surface,
          colorScheme: const ColorScheme.dark(
            primary: AppColors.brand,
            surface: AppColors.surface,
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: AppColors.card,
            titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            contentTextStyle: TextStyle(color: AppColors.textExpression, fontSize: 14),
          ),
          fontFamily: 'Roboto',
        ),
        home: const CalculatorScreen(),
      ),
    );
  }
}
