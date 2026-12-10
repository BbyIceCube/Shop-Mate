import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_calculator/database/database_helper.dart';
import 'package:shop_calculator/main.dart';
import 'package:shop_calculator/providers/calculator_provider.dart';
import 'package:shop_calculator/providers/theme_provider.dart';
import 'package:shop_calculator/screens/calculator_screen.dart';
import 'package:shop_calculator/screens/history_screen.dart';
import 'package:shop_calculator/utils/constants.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('Calculator auto-saves on =, updates Paid/Change and restored bills in place',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    // Verify key elements exist and SAVE button is removed
    expect(find.text('Shop Mate'), findsOneWidget);
    expect(find.text('='), findsOneWidget);
    expect(find.text('SAVE'), findsNothing);
    expect(find.text('%'), findsOneWidget);
    expect(find.text('DEL'), findsOneWidget);
    expect(find.byKey(const Key('del_button')), findsOneWidget);
    // '%' sits directly above '÷' and 'DEL' sits to the right of '%'
    expect(
      tester.getCenter(find.text('%')).dx,
      closeTo(tester.getCenter(find.text('÷')).dx, 2.0),
    );
    expect(
      tester.getCenter(find.text('%')).dy,
      lessThan(tester.getCenter(find.text('÷')).dy),
    );
    expect(
      tester.getCenter(find.byKey(const Key('del_button'))).dx,
      greaterThan(tester.getCenter(find.text('%')).dx),
    );

    // Tap '1', '2', '5', '+', '3', '00'
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();

    // Press '=' -> evaluates AND auto-saves immediately
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    // Verify result is 425, Paid button appears, and 'Bill Saved ✓' feedback is shown
    expect(find.text('425'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Bill Saved ✓'), findsOneWidget);

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    expect(calc.recentSaved.length, 1);
    expect(calc.recentSaved.first.result, '425');
    expect(calc.recentSaved.first.paidMinor, isNull);
    final firstBillId = calc.recentSaved.first.id;

    // Repeated '=' on unchanged bill must NOT create a duplicate record
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.recentSaved.length, 1);
    expect((await DatabaseHelper.instance.getAll()).length, 1);

    // Enter Paid = 500 -> Change: 75, then Paid = 300 -> Short: 125
    await tester.tap(find.text('Paid'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();
    expect(find.text('Change: 75'), findsOneWidget);

    await tester.tap(find.byKey(const Key('del_button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('del_button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('del_button')));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();
    expect(find.text('Short: 125'), findsOneWidget);

    // Press '=' after editing Paid -> updates the SAME record with paidMinor & changeMinor
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.recentSaved.length, 1);
    expect(calc.recentSaved.first.id, firstBillId);
    expect(calc.recentSaved.first.result, '425');
    expect(calc.recentSaved.first.paidMinor, 30000);
    expect(calc.recentSaved.first.changeMinor, -12500);

    // Pressing C clears paid field, and restoring saved bill brings paid & short back
    await tester.tap(find.text('C'));
    await tester.pump();
    expect(calc.paidInput, '');
    expect(find.text('Short: 125'), findsNothing);

    calc.restoreSaved(calc.recentSaved.first);
    await tester.pump();
    expect(calc.paidInput, '300');
    expect(find.text('Short: 125'), findsOneWidget);

    // Edit restored bill (+ 50) and press '=' -> updates existing record in place
    final savedCountBefore = calc.recentSaved.length;
    calc.restoreSaved(calc.recentSaved.first);
    await tester.pump();
    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.result, '475');
    expect(calc.changeMinor, isNull);
    expect(calc.recentSaved.length, savedCountBefore);
    expect(calc.recentSaved.first.id, firstBillId);
    expect(calc.recentSaved.first.result, '475');

    // Add to memory, then verify next digit starts fresh and M+ shows running total
    await tester.tap(find.text('M+'));
    await tester.pump();
    expect(calc.memory, 475.0);
    expect(calc.result, '475');

    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(calc.expression, '50');
    await tester.tap(find.text('M+'));
    await tester.pump();
    expect(calc.memory, 525.0);
    expect(calc.result, '525');

    // Tapping '=' right after M+ stores the M+ value instead of showing a warning
    final countBeforeMemorySave = (await DatabaseHelper.instance.getAll()).length;
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.feedbackIsWarning, isFalse);
    expect(calc.feedbackMessage, 'Bill Saved ✓');
    expect(calc.result, '525');
    expect((await DatabaseHelper.instance.getAll()).length, countBeforeMemorySave + 1);
    expect(calc.recentSaved.first.result, '525');

    // Recall all M+ numbers as editable expression, edit, and tap '=' -> updates M+ WITHOUT saving bill
    final countBeforeMemoryEdit = (await DatabaseHelper.instance.getAll()).length;
    calc.recallMemoryExpression();
    await tester.pump();
    expect(calc.expression, '475+50');
    expect(calc.hasEvaluated, isFalse);
    expect(calc.result, '525');

    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.result, '625');
    expect(calc.memory, 625.0);
    expect((await DatabaseHelper.instance.getAll()).length, countBeforeMemoryEdit);

    // Verify AC clears expression, result, and memory
    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(calc.expression, '');
    expect(calc.result, '0');
    expect(calc.memory, 0.0);

    // Invalid key operations should trigger warning feedback
    await tester.tap(find.text('+'));
    await tester.pump();
    expect(calc.feedbackIsWarning, isTrue);
    expect(calc.feedbackMessage, 'Enter a number first');

    calc.updateExpression('12a');
    await tester.pump();
    expect(calc.expression, '12');
    expect(calc.feedbackIsWarning, isTrue);
    expect(calc.feedbackMessage, 'Invalid key');

    // Wait for feedback timer to clear cleanly
    await tester.pump(const Duration(seconds: 3));

    // Verify long expression auto-scrolls horizontally to the latest number
    await tester.tap(find.text('AC'));
    await tester.pumpAndSettle();
    const longInput = '80000+5000+500+700+900+12345';
    for (final ch in longInput.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final exprField = tester.widget<TextField>(find.byType(TextField).first);
    final exprScroll = exprField.scrollController!;
    expect(exprScroll.hasClients, isTrue);
    expect(exprScroll.position.maxScrollExtent, greaterThan(0));
    expect(exprScroll.offset, closeTo(exprScroll.position.maxScrollExtent, 1.0));
  });

  testWidgets('Keypad fits narrow screens with scaled text without RenderFlex overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(310, 720);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    expect(find.text('SAVE'), findsNothing);
    expect(find.text('%'), findsOneWidget);
    expect(find.text('DEL'), findsOneWidget);
    expect(find.byKey(const Key('del_button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto-save skips empty/error, handles Enter key, and updates bills restored from Sale History',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final calc = Provider.of<CalculatorProvider>(screenContext, listen: false);
    calc.allClear();
    await tester.pump();

    // 1. Empty '=' must NOT save
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.feedbackIsWarning, isTrue);
    expect(calc.feedbackMessage, 'Enter a calculation first');
    expect((await DatabaseHelper.instance.getAll()).isEmpty, isTrue);

    // 2. Division by zero on '=' must NOT save
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('0').last);
    await tester.pump();
    await tester.tap(find.text('÷'));
    await tester.pump();
    await tester.tap(find.text('0').last);
    await tester.pump();
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.result, 'Cannot divide by zero');
    expect(calc.feedbackIsWarning, isTrue);
    expect((await DatabaseHelper.instance.getAll()).isEmpty, isTrue);

    await tester.tap(find.text('C'));
    await tester.pump();

    // 3. Valid expression with physical Enter auto-saves 1 bill
    calc.appendDigit('1');
    calc.appendDigit('0');
    calc.appendDigit('0');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Bill Saved ✓'), findsOneWidget);
    expect(calc.recentSaved.length, 1);
    expect(calc.recentSaved.first.result, '100');

    // Second distinct bill: 250 = -> auto-saves as 2nd bill
    calc.appendDigit('2');
    calc.appendDigit('5');
    calc.appendDigit('0');
    await calc.evaluate();
    await tester.pumpAndSettle();
    expect(calc.recentSaved.length, 2);
    expect(calc.recentSaved.first.result, '250');

    // Navigate to Sale History, verify total/count (and no payment selector/breakdown), tap first bill to restore
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.text('2 sales'), findsOneWidget);
    expect(find.text('Total: 350'), findsOneWidget);
    expect(find.text('Mobile Pay'), findsNothing);
    expect(find.text('Credit'), findsNothing);

    await tester.tap(find.text('2 sales'));
    await tester.pumpAndSettle();
    expect(find.text('Total: 350'), findsOneWidget);
    expect(find.text('Mobile Pay'), findsNothing);

    // Tap the '100' bill in DateSalesScreen -> restores into CalculatorScreen
    await tester.tap(find.text('= 100'));
    await tester.pumpAndSettle();

    // Edit restored bill (+ 50 =) -> updates existing record in place (still 2 bills total, total = 400)
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    final allAfterEdit = await DatabaseHelper.instance.getAll();
    expect(allAfterEdit.length, 2);
    expect(allAfterEdit.any((b) => b.result == '150'), isTrue);
    expect(allAfterEdit.any((b) => b.result == '100'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved results and Sale History tiles keep total visible when expression is long',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final calc = Provider.of<CalculatorProvider>(screenContext, listen: false);
    calc.allClear();
    await tester.pump();

    const longExpr = '10000+20000+30000+40000+50000+60000';
    for (final ch in longExpr.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
    }
    await calc.evaluate();
    await tester.pumpAndSettle();

    // Recent saved results bar must still show '= 210,000' without recall arrow icon
    expect(find.text('= 210,000'), findsOneWidget);
    expect(find.byIcon(Icons.replay_rounded), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 sale'));
    await tester.pumpAndSettle();

    // Sale History detail tile must also keep '= 210,000' visible
    expect(find.text('= 210,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Drawer includes Light Theme button above footer and toggles theme mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    expect(AppColors.isLightMode, isFalse);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    final toggleFinder = find.byKey(const Key('drawer_theme_toggle'));
    final footerFinder = find.textContaining('Group Info');
    expect(toggleFinder, findsOneWidget);
    expect(footerFinder, findsOneWidget);
    expect(tester.getBottomLeft(toggleFinder).dy, lessThan(tester.getTopLeft(footerFinder).dy));

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final theme = Provider.of<ThemeProvider>(screenContext, listen: false);
    expect(theme.isLightMode, isTrue);
    expect(AppColors.isLightMode, isTrue);
    expect(Theme.of(screenContext).brightness, Brightness.light);

    // Toggle back to dark mode cleanly
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(theme.isLightMode, isFalse);
    expect(AppColors.isLightMode, isFalse);
    expect(Theme.of(screenContext).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved results bar shows 3 lines and scrolls when more than 3 bills exist',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final calc = Provider.of<CalculatorProvider>(screenContext, listen: false);
    calc.allClear();
    await tester.pump();

    for (final expr in ['11+1', '22+2', '33+3', '44+4', '55+5']) {
      for (final ch in expr.split('')) {
        if (ch == '+') {
          calc.appendOperator('+');
        } else {
          calc.appendDigit(ch);
        }
      }
      await calc.evaluate();
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(calc.recentSaved.length, 5);
    final viewportFinder = find.byKey(const Key('saved_results_viewport'));
    final scrollViewFinder = find.byKey(const Key('saved_results_scroll'));
    expect(viewportFinder, findsOneWidget);
    expect(scrollViewFinder, findsOneWidget);

    final scrollWidget = tester.widget<SingleChildScrollView>(scrollViewFinder);
    final controller = scrollWidget.controller!;
    expect(controller.position.maxScrollExtent, greaterThan(0));

    // Latest 3 are visible with newest ('= 60') at the bottom: 36 -> 48 -> 60
    expect(
      tester.getTopLeft(find.text('= 36')).dy,
      lessThan(tester.getTopLeft(find.text('= 48')).dy),
    );
    expect(
      tester.getTopLeft(find.text('= 48')).dy,
      lessThan(tester.getTopLeft(find.text('= 60')).dy),
    );

    // Oldest bill ('= 12') sits above the 3-line viewport until scrolled up
    final viewportTop = tester.getTopLeft(viewportFinder).dy;
    expect(tester.getBottomLeft(find.text('= 12')).dy, lessThanOrEqualTo(viewportTop + 1));

    await tester.drag(scrollViewFinder, const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    expect(tester.getTopLeft(find.text('= 12')).dy, greaterThanOrEqualTo(viewportTop - 1));

    await tester.tap(find.text('= 12'));
    await tester.pumpAndSettle();
    expect(calc.expression, '11+1');
    expect(calc.result, '12');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Percentage button evaluates discount/ratio and auto-saves on =',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    calc.allClear();
    await tester.pump();

    // 1000 - 10% = 900
    for (final label in ['1', '0', '00', '-', '1', '0', '%', '=']) {
      await tester.tap(label == '0' ? find.text('0').last : find.text(label));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(calc.expression, '1000-10%');
    expect(calc.result, '900');
    expect(calc.recentSaved.first.result, '900');
    expect(tester.takeException(), isNull);
  });
}
