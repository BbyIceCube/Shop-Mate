import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/config/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/route_transitions.dart';
import '../../../history/presentation/screens/history_screen.dart';
import '../../../settings/presentation/providers/language_provider.dart';
import '../../../settings/presentation/providers/theme_provider.dart';
import '../providers/calculator_provider.dart';
import '../widgets/app_drawer.dart';
import '../widgets/calculator_keypad.dart';
import '../widgets/display_panel.dart';

/// Primary cashier calculator screen designed for rapid continuous bill calculations.
class CalculatorScreen extends StatefulWidget {
  final Widget? drawer;

  const CalculatorScreen({super.key, this.drawer});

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
      buildSlideFadeRoute(
        const HistoryScreen(),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        beginOffsetX: 0.08,
      ),
    );
  }

  KeyEventResult _handleHardwareKey(FocusNode node, KeyEvent event, CalculatorProvider calc) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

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

  Widget _buildKeypad(CalculatorProvider calc) {
    return CalculatorKeypad(
      delButtonKey: const Key('del_button'),
      onMemoryAdd: () => calc.memoryAdd(),
      onMemorySubtract: () => calc.memorySubtract(),
      onPercentage: () => calc.appendPercentage(),
      onDelete: () => calc.deleteLast(),
      onAllClear: () => calc.allClear(),
      onClear: () => calc.clear(),
      onOperator: (op) => calc.appendOperator(op),
      onDigit: (d) => calc.appendDigit(d),
      onDecimal: () => calc.appendDecimal(),
      onEvaluate: () => calc.evaluate(),
    );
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
        drawer: widget.drawer ?? const ShopMateDrawer(),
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
                                      child: const DisplayPanel(),
                                    ),
                                  ),
                                ),
                                SizedBox(width: gap),
                                Expanded(
                                  flex: 6,
                                  child: _buildKeypad(calc),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          Expanded(
                            flex: 9,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2.0),
                              child: const DisplayPanel(),
                            ),
                          ),
                          SizedBox(height: gap),
                          Expanded(
                            flex: 11,
                            child: _buildKeypad(calc),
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
}
