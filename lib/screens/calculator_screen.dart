import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/calculator_provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import '../widgets/calculator_button.dart';
import '../widgets/display_panel.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'standard_calculator_screen.dart';
import 'unit_converter_screen.dart';

/// Primary cashier calculator screen designed for rapid continuous bill calculations.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CalculatorProvider>().loadRecentSaved();
      }
    });
  }

  void _openHistory(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const HistoryScreen(),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  KeyEventResult _handleHardwareKey(FocusNode node, KeyEvent event, CalculatorProvider calc) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    // Skip if a TextField already handles the key via _CalculatorKeyFormatter
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary != node && primary.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }

    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed ||
        HardwareKeyboard.instance.isMetaPressed) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      calc.deleteLast();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      calc.evaluate();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      calc.clear();
      return KeyEventResult.handled;
    }

    final ch = event.character;
    if (ch == null || ch.isEmpty || ch.codeUnitAt(0) < 32) {
      return KeyEventResult.ignored;
    }

    if (RegExp(r'^[0-9]$').hasMatch(ch)) {
      calc.appendDigit(ch);
      return KeyEventResult.handled;
    }
    if (ch == '.') {
      calc.appendDecimal();
      return KeyEventResult.handled;
    }
    if (ch == '+' || ch == '-') {
      calc.appendOperator(ch);
      return KeyEventResult.handled;
    }
    if (ch == '*' || ch == '×') {
      calc.appendOperator('×');
      return KeyEventResult.handled;
    }
    if (ch == '/' || ch == '÷') {
      calc.appendOperator('÷');
      return KeyEventResult.handled;
    }
    if (ch == '%') {
      calc.appendPercentage();
      return KeyEventResult.handled;
    }
    if (ch == '=') {
      calc.evaluate();
      return KeyEventResult.handled;
    }

    calc.showWarning("Invalid key: '$ch'");
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final calc = context.read<CalculatorProvider>();
    context.watch<ThemeProvider>();
    context.watch<LanguageProvider>();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _handleHardwareKey(node, event, calc),
      child: Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: const Text("Shop Mate"),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: AppStrings.viewHistory,
            onPressed: () => _openHistory(context),
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscapeWide = constraints.maxWidth > 700 && constraints.maxHeight < 620;
            final gap = constraints.maxHeight < 660 ? 3.0 : 5.0;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isLandscapeWide ? 960 : 540,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 6.0),
                  child: Column(
                    children: [
                      if (isLandscapeWide)
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                                  child: SingleChildScrollView(
                                    child: DisplayPanel(),
                                  ),
                                ),
                              ),
                              SizedBox(width: gap),
                              Expanded(
                                flex: 6,
                                child: _buildKeypadCard(context, calc),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        // 2. Display Card (45% of remaining space below header bar)
                        Expanded(
                          flex: 9,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2.0),
                            child: DisplayPanel(),
                          ),
                        ),

                        SizedBox(height: gap),

                        // 3. Keypad Card (55% of remaining space below header bar)
                        Expanded(
                          flex: 11,
                          child: _buildKeypadCard(context, calc),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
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
              onTap: () => _openDrawerRoute(context, const StandardCalculatorScreen()),
            ),
            ListTile(
              leading: Icon(Icons.swap_horiz, color: AppColors.textExpression),
              title: Text(
                "Unit converter",
                style: TextStyle(color: AppColors.textResult, fontWeight: FontWeight.w500),
              ),
              onTap: () => _openDrawerRoute(context, const UnitConverterScreen()),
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
              onTap: () => _openDrawerRoute(context, const SettingsScreen()),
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

  void _openDrawerRoute(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => screen,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  Widget _buildKeypadCard(BuildContext context, CalculatorProvider calc) {
    return Column(
      children: [
          // Row 1: M+, M-, %, DEL
          Expanded(
            flex: 1,
            child: Row(
              children: [
                CalculatorButton(
                  label: "M+",
                  backgroundColor: AppColors.memoryKey,
                  textColor: AppColors.memoryKeyText,
                  onTap: () => calc.memoryAdd(),
                ),
                CalculatorButton(
                  label: "M-",
                  backgroundColor: AppColors.memoryKey,
                  textColor: AppColors.memoryKeyText,
                  onTap: () => calc.memorySubtract(),
                ),
                CalculatorButton(
                  label: "%",
                  backgroundColor: AppColors.actionKey,
                  textColor: AppColors.actionKeyText,
                  fontSize: 22,
                  onTap: () => calc.appendPercentage(),
                ),
                CalculatorButton(
                  key: const Key('del_button'),
                  label: "DEL",
                  backgroundColor: AppColors.actionKey,
                  textColor: AppColors.actionKeyText,
                  repeatOnHold: true,
                  onTap: () => calc.deleteLast(),
                ),
              ],
            ),
          ),

          // Row 2: AC, C, ÷, ×
          Expanded(
            flex: 1,
            child: Row(
              children: [
                CalculatorButton(
                  label: "AC",
                  backgroundColor: AppColors.iosRed,
                  textColor: Colors.white,
                  fontSize: 20,
                  onTap: () => calc.allClear(),
                ),
                CalculatorButton(
                  label: "C",
                  backgroundColor: AppColors.actionKey,
                  textColor: AppColors.actionKeyText,
                  onTap: () => calc.clear(),
                ),
                CalculatorButton(
                  label: "÷",
                  backgroundColor: AppColors.opKey,
                  textColor: AppColors.opKeyText,
                  fontSize: 26,
                  onTap: () => calc.appendOperator("÷"),
                ),
                CalculatorButton(
                  label: "×",
                  backgroundColor: AppColors.opKey,
                  textColor: AppColors.opKeyText,
                  fontSize: 26,
                  onTap: () => calc.appendOperator("×"),
                ),
              ],
            ),
          ),

          // Row 3: 7, 8, 9, -
          Expanded(
            flex: 1,
            child: Row(
              children: [
                CalculatorButton(
                  label: "7",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("7"),
                ),
                CalculatorButton(
                  label: "8",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("8"),
                ),
                CalculatorButton(
                  label: "9",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("9"),
                ),
                CalculatorButton(
                  label: "-",
                  backgroundColor: AppColors.opKey,
                  textColor: AppColors.opKeyText,
                  fontSize: 28,
                  onTap: () => calc.appendOperator("-"),
                ),
              ],
            ),
          ),

          // Row 4: 4, 5, 6, +
          Expanded(
            flex: 1,
            child: Row(
              children: [
                CalculatorButton(
                  label: "4",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("4"),
                ),
                CalculatorButton(
                  label: "5",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("5"),
                ),
                CalculatorButton(
                  label: "6",
                  backgroundColor: AppColors.numKey,
                  textColor: AppColors.numKeyText,
                  onTap: () => calc.appendDigit("6"),
                ),
                CalculatorButton(
                  label: "+",
                  backgroundColor: AppColors.opKey,
                  textColor: AppColors.opKeyText,
                  fontSize: 26,
                  onTap: () => calc.appendOperator("+"),
                ),
              ],
            ),
          ),

          // Lower Keypad Block (Rows 5-6: Digits 1-3, 00-0-. on left; 2-row tall '=' on right)
          Expanded(
            flex: 2,
            child: Row(
              children: [
                // Left 3 columns
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      // Digits: 1, 2, 3
                      Expanded(
                        child: Row(
                          children: [
                            CalculatorButton(
                              label: "1",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              onTap: () => calc.appendDigit("1"),
                            ),
                            CalculatorButton(
                              label: "2",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              onTap: () => calc.appendDigit("2"),
                            ),
                            CalculatorButton(
                              label: "3",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              onTap: () => calc.appendDigit("3"),
                            ),
                          ],
                        ),
                      ),

                      // Bottom digits: 00, 0, .
                      Expanded(
                        child: Row(
                          children: [
                            CalculatorButton(
                              label: "00",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              onTap: () => calc.appendDigit("00"),
                            ),
                            CalculatorButton(
                              label: "0",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              onTap: () => calc.appendDigit("0"),
                            ),
                            CalculatorButton(
                              label: ".",
                              backgroundColor: AppColors.numKey,
                              textColor: AppColors.numKeyText,
                              fontSize: 26,
                              onTap: () => calc.appendDecimal(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Right 1 column: 2-row tall '=' button
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      CalculatorButton(
                        label: "=",
                        backgroundColor: AppColors.equalsKey,
                        textColor: AppColors.equalsKeyText,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        onTap: () => calc.evaluate(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  }
}
