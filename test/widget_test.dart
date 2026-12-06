import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_calculator/database/database_helper.dart';
import 'package:shop_calculator/main.dart';
import 'package:shop_calculator/models/history_model.dart';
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

  testWidgets('Calculator evaluates with = and saves only with SAVE button', (WidgetTester tester) async {
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pump();

    // Verify key elements exist
    expect(find.text('Shop Mate'), findsOneWidget);
    expect(find.text('='), findsOneWidget);

    // Tap '1', '2', '5', '+', '3', '0', '0'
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

    // Press '=' (evaluates, does not auto save)
    await tester.tap(find.text('='));
    await tester.pump();

    // Verify result is 425 and Paid button appears
    expect(find.text('425'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    // Enter Paid = 500 -> Change: 75, then Paid = 300 -> Short: 125
    await tester.tap(find.text('Paid'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();
    expect(find.text('Change: 75'), findsOneWidget);

    await tester.tap(find.text('DEL'));
    await tester.pump();
    await tester.tap(find.text('DEL'));
    await tester.pump();
    await tester.tap(find.text('DEL'));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.tap(find.text('00'));
    await tester.pump();
    expect(find.text('Short: 125'), findsOneWidget);

    // Verify that '=' did NOT show 'Bill Saved ✓' (no auto-save)
    expect(find.text('Bill Saved ✓'), findsNothing);

    // Trigger save -> opens payment options, then selecting Cash persists paid_minor & change_minor
    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    await calc.save();
    await tester.pump();
    await calc.selectPaymentType(PaymentType.cash);
    await tester.pump();

    // Verify calculation and paid/change saved in recent saved list
    expect(calc.recentSaved.isNotEmpty, isTrue);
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

    // Restore the saved bill, edit it (+ 50), and save — should update existing record, not add a new one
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
    await tester.pump();
    expect(calc.result, '475');
    expect(calc.changeMinor, isNull);

    await calc.save();
    await tester.pump();
    await calc.selectPaymentType(PaymentType.cash);
    await tester.pump();
    expect(calc.recentSaved.length, savedCountBefore);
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

    // Recall all M+ numbers as an editable expression, edit, and tap '=' to update M+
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
    await tester.pump();
    expect(calc.result, '625');
    expect(calc.memory, 625.0);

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

    expect(find.text('SAVE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Payment type defaults, switches in-place on SAVE, updates on edit, and breaks down in Sale History',
      (WidgetTester tester) async {
    await DatabaseHelper.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final calc = Provider.of<CalculatorProvider>(screenContext, listen: false);
    calc.allClear();
    await tester.pump();

    // First bill: 100 = SAVE -> opens segmented control with Cash default, NOT saved yet
    calc.appendDigit('1');
    calc.appendDigit('0');
    calc.appendDigit('0');
    calc.evaluate();
    await tester.pump();
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('payment_type_selector')), findsOneWidget);
    expect(find.text('Bill Saved ✓'), findsNothing);
    expect(calc.selectedPaymentType, PaymentType.cash);
    expect(calc.recentSaved.length, 0);

    // Tap Mobile Pay on segmented control -> saves bill, disappears in one click, shows "Bill Saved ✓"
    await tester.tap(find.text('Mobile Pay'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment_type_selector')), findsNothing);
    expect(find.text('Bill Saved ✓'), findsOneWidget);
    expect(calc.recentSaved.length, 1);
    expect(calc.recentSaved.first.paymentType, PaymentType.mobile);

    // Second bill: 250 = SAVE -> defaults to Mobile Pay (last used), still NOT saved until selected
    calc.appendDigit('2');
    calc.appendDigit('5');
    calc.appendDigit('0');
    calc.evaluate();
    await tester.pump();
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dismiss_payment_selector')), findsNothing);
    expect(find.byKey(const Key('payment_type_selector')), findsOneWidget);
    expect(calc.selectedPaymentType, PaymentType.mobile);
    expect(calc.recentSaved.length, 1);

    // Tapping outside the payment widget cancels/closes it without saving or showing "Bill Saved ✓"
    await tester.tap(find.text('Shop Mate'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment_type_selector')), findsNothing);
    expect(find.text('Bill Saved ✓'), findsNothing);
    expect(calc.recentSaved.length, 1);

    // Tap SAVE again on 250 and select Mobile Pay -> now saves as 2nd bill
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mobile Pay'));
    await tester.pumpAndSettle();
    expect(find.text('Bill Saved ✓'), findsOneWidget);
    expect(calc.recentSaved.length, 2);
    expect(calc.recentSaved.first.result, '250');
    expect(calc.recentSaved.first.paymentType, PaymentType.mobile);

    // Restore first bill (100): payment selector stays hidden until SAVE is tapped
    final firstBill = calc.recentSaved.last;
    calc.restoreSaved(firstBill);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment_type_selector')), findsNothing);

    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment_type_selector')), findsOneWidget);
    await tester.tap(find.text('Credit'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment_type_selector')), findsNothing);

    expect(calc.recentSaved.length, 2);
    final updatedFirst = calc.recentSaved.firstWhere((e) => e.id == firstBill.id);
    expect(updatedFirst.paymentType, PaymentType.credit);

    // Wait for feedback timer, then navigate to Sale History and verify daily breakdown + detail badges
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(HistoryScreen), findsOneWidget);
    expect(find.text('2 sales'), findsOneWidget);
    expect(find.text('Total: 350'), findsOneWidget);

    // Open date detail screen, verify badges & breakdown, and change Credit -> Cash directly from tile badge
    await tester.tap(find.text('2 sales'));
    await tester.pumpAndSettle();
    expect(find.text('250'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Mobile Pay'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);

    await tester.tap(find.text('Credit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash').last);
    await tester.pumpAndSettle();

    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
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
    calc.evaluate();
    await tester.pump();
    await calc.save();
    await calc.selectPaymentType(PaymentType.cash);
    await tester.pumpAndSettle();

    // Recent saved results bar must still show '= 210,000'
    expect(find.text('= 210,000'), findsOneWidget);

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
}
