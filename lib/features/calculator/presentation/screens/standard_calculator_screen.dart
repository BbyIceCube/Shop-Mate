import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../history/presentation/screens/standard_history_screen.dart';
import '../../../settings/presentation/providers/theme_provider.dart';
import '../providers/standard_calculator_provider.dart';
import '../widgets/calculator_keypad.dart';
import '../widgets/standard_display_panel.dart';

/// Standard standalone calculator with memory (M+, M-, M:), Saved Results,
/// and History — without Paid/Change or any shopkeeper sales terminology.
class StandardCalculatorScreen extends StatelessWidget {
  final Widget? drawer;

  const StandardCalculatorScreen({super.key, this.drawer});

  KeyEventResult _handleKey(
    FocusNode node,
    KeyEvent event,
    StandardCalculatorProvider calc,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace) {
      calc.deleteLast();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.escape) {
      calc.allClear();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      calc.evaluate();
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch == null || ch.isEmpty) return KeyEventResult.ignored;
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
    return KeyEventResult.ignored;
  }

  Widget _buildKeypad(StandardCalculatorProvider calc) {
    return CalculatorKeypad(
      delButtonKey: const Key('std_del_button'),
      delFontSize: 18,
      mulDivFontSize: 28,
      minusFontSize: 32,
      plusFontSize: 30,
      onMemoryAdd: calc.memoryAdd,
      onMemorySubtract: calc.memorySubtract,
      onPercentage: calc.appendPercentage,
      onDelete: calc.deleteLast,
      onAllClear: calc.allClear,
      onClear: calc.clear,
      onOperator: calc.appendOperator,
      onDigit: calc.appendDigit,
      onDecimal: calc.appendDecimal,
      onEvaluate: calc.evaluate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final calc = context.watch<StandardCalculatorProvider>();
    context.watch<ThemeProvider>();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _handleKey(node, event, calc),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: drawer != null
              ? Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu),
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                )
              : IconButton(
                  icon: Icon(Icons.arrow_back, color: AppColors.textResult),
                  onPressed: () => Navigator.pop(context),
                ),
          title: const Text('Calculator'),
          actions: [
            IconButton(
              key: const Key('standard_history_button'),
              icon: const Icon(Icons.history),
              tooltip: 'History',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StandardHistoryScreen()),
                );
              },
            ),
          ],
        ),
        drawer: drawer,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscapeWide =
                  constraints.maxWidth > 700 && constraints.maxHeight < 620;
              final gap = constraints.maxHeight < 660 ? 3.0 : 5.0;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isLandscapeWide ? 960 : 540,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 6.0),
                    child: isLandscapeWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                                  child: SingleChildScrollView(
                                    child: StandardDisplayPanel(calc: calc),
                                  ),
                                ),
                              ),
                              SizedBox(width: gap),
                              Expanded(
                                flex: 6,
                                child: _buildKeypad(calc),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Expanded(
                                flex: 9,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                                  child: StandardDisplayPanel(calc: calc),
                                ),
                              ),
                              SizedBox(height: gap),
                              Expanded(
                                flex: 11,
                                child: _buildKeypad(calc),
                              ),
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
