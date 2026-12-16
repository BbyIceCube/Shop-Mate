import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_calculator/core/config/app_strings.dart';
import 'package:shop_calculator/core/theme/app_colors.dart';
import 'package:shop_calculator/core/widgets/calculator_button.dart';
import 'package:shop_calculator/features/calculator/presentation/providers/calculator_provider.dart';
import 'package:shop_calculator/features/calculator/presentation/screens/calculator_screen.dart';
import 'package:shop_calculator/features/calculator/presentation/widgets/display_panel.dart';
import 'package:shop_calculator/features/converter/presentation/screens/converter_detail_screen.dart';
import 'package:shop_calculator/features/history/data/history_repository.dart';
import 'package:shop_calculator/features/history/domain/history_model.dart';
import 'package:shop_calculator/features/history/presentation/screens/history_screen.dart';
import 'package:shop_calculator/features/settings/presentation/providers/theme_provider.dart';
import 'package:shop_calculator/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('Calculator auto-saves on =, updates Paid/Change and restored bills in place',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    // Verify key elements exist and SAVE button is removed
    expect(find.text('Shop Mate'), findsOneWidget);
    expect(find.text('='), findsOneWidget);
    expect(find.text('SAVE'), findsNothing);
    expect(find.text('%'), findsOneWidget);
    expect(find.text('DEL'), findsOneWidget);
    expect(find.byKey(const Key('del_button')), findsOneWidget);
    // M: memory pill sits on the left side under the date/time, to the left of Saved Results
    expect(
      tester.getTopLeft(find.textContaining('M:')).dx,
      lessThan(tester.getTopLeft(find.text('Saved Results')).dx),
    );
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
    expect((await HistoryRepository.instance.getAll()).length, 1);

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
    final countBeforeMemorySave = (await HistoryRepository.instance.getAll()).length;
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(calc.feedbackIsWarning, isFalse);
    expect(calc.feedbackMessage, 'Bill Saved ✓');
    expect(calc.result, '525');
    expect((await HistoryRepository.instance.getAll()).length, countBeforeMemorySave + 1);
    expect(calc.recentSaved.first.result, '525');

    // Recall all M+ numbers as editable expression, edit, and tap '=' -> updates M+ WITHOUT saving bill
    final countBeforeMemoryEdit = (await HistoryRepository.instance.getAll()).length;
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
    expect((await HistoryRepository.instance.getAll()).length, countBeforeMemoryEdit);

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

    // Verify long expression wraps across lines and caps at 3 lines with leading '...'
    await tester.tap(find.text('AC'));
    await tester.pumpAndSettle();
    calc.appendDigit('1');
    await tester.pumpAndSettle();
    final activeOneLineHeight = tester.getSize(find.byType(TextField).first).height;

    const twoLineInput = '+80000+5000+500+700+900+12345';
    for (final ch in twoLineInput.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final exprField = tester.widget<TextField>(find.byType(TextField).first);
    expect(exprField.maxLines, 3);
    final twoLineExprHeight = tester.getSize(find.byType(TextField).first).height;
    expect(twoLineExprHeight, greaterThan(activeOneLineHeight));

    // Add enough digits/operators to exceed 3 lines -> displays leading '...' while keeping 3-line max height
    const extraInput = '+100+200+300+400+500+600+700+800+900+1000+2000+3000';
    for (final ch in extraInput.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final threeLineExprHeight = tester.getSize(find.byType(TextField).first).height;
    expect(threeLineExprHeight, lessThanOrEqualTo(activeOneLineHeight * 3.2));
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('...') && (w.data ?? '').endsWith('3000'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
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
    // M: memory pill sits on the left side under the date/time, to the left of Saved Results
    expect(
      tester.getTopLeft(find.textContaining('M:')).dx,
      lessThan(tester.getTopLeft(find.text('Saved Results')).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto-save skips empty/error, handles Enter key, and updates bills restored from Sale History',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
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
    expect((await HistoryRepository.instance.getAll()).isEmpty, isTrue);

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
    expect((await HistoryRepository.instance.getAll()).isEmpty, isTrue);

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
    await tester.tap(find.byIcon(Icons.history));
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

    final allAfterEdit = await HistoryRepository.instance.getAll();
    expect(allAfterEdit.length, 2);
    expect(allAfterEdit.any((b) => b.result == '150'), isTrue);
    expect(allAfterEdit.any((b) => b.result == '100'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved results and Sale History tiles keep total visible when expression is long',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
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
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 sale'));
    await tester.pumpAndSettle();

    // Sale History detail tile must also keep '= 210,000' visible
    expect(find.text('= 210,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Drawer includes Settings button above footer and toggles Theme inside Settings',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    expect(AppColors.isLightMode, isFalse);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('drawer_theme_toggle')), findsNothing);
    expect(find.text('Light Theme'), findsNothing);

    final settingsTileFinder = find.byKey(const Key('drawer_settings_tile'));
    final footerFinder = find.textContaining('Shop Mate : Quick bill calculator');
    expect(settingsTileFinder, findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(footerFinder, findsOneWidget);
    expect(tester.getBottomLeft(settingsTileFinder).dy, lessThan(tester.getTopLeft(footerFinder).dy));

    await tester.tap(settingsTileFinder);
    await tester.pumpAndSettle();

    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Eng'), findsOneWidget);
    expect(find.text('မြန်မာ'), findsOneWidget);
    final langToggleFinder = find.byKey(const Key('settings_language_toggle'));
    final langThumbFinder = find.byKey(const Key('settings_language_thumb'));
    expect(langToggleFinder, findsOneWidget);
    expect(tester.getCenter(langThumbFinder).dx, lessThan(tester.getCenter(langToggleFinder).dx));
    await tester.tap(langToggleFinder);
    await tester.pumpAndSettle();
    expect(tester.getCenter(langThumbFinder).dx, greaterThan(tester.getCenter(langToggleFinder).dx));

    final settingsToggleFinder = find.byKey(const Key('settings_theme_toggle'));
    final thumbFinder = find.byKey(const Key('settings_theme_thumb'));
    expect(settingsToggleFinder, findsOneWidget);
    expect(thumbFinder, findsOneWidget);

    // Dark theme (default): round thumb sits on the right side of the pill switch
    expect(
      tester.getCenter(thumbFinder).dx,
      greaterThan(tester.getCenter(settingsToggleFinder).dx),
    );

    await tester.tap(settingsToggleFinder);
    await tester.pumpAndSettle();

    final settingsContext = tester.element(find.text('Theme'));
    final theme = Provider.of<ThemeProvider>(settingsContext, listen: false);
    expect(theme.isLightMode, isTrue);
    expect(AppColors.isLightMode, isTrue);
    expect(Theme.of(settingsContext).brightness, Brightness.light);
    // Light theme: round thumb sits on the left side of the pill switch
    expect(
      tester.getCenter(thumbFinder).dx,
      lessThan(tester.getCenter(settingsToggleFinder).dx),
    );

    // Return to CalculatorScreen in Light theme and verify keypad buttons have crisp visible borders
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    final key7Container = tester
        .widgetList<AnimatedContainer>(
          find.descendant(
            of: find.widgetWithText(CalculatorButton, '7'),
            matching: find.byType(AnimatedContainer),
          ),
        )
        .first;
    final key7Border = (key7Container.decoration as BoxDecoration).border! as Border;
    expect(key7Border.top.width, 1.0);
    expect(key7Border.top.color, AppColors.keypadKeyBorder);

    // Open Settings again and toggle back to dark mode cleanly (thumb returns to the right)
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer_settings_tile')));
    await tester.pumpAndSettle();
    await tester.tap(settingsToggleFinder);
    await tester.pumpAndSettle();
    expect(theme.isLightMode, isFalse);
    expect(AppColors.isLightMode, isFalse);
    expect(Theme.of(tester.element(find.text('Theme'))).brightness, Brightness.dark);
    expect(
      tester.getCenter(thumbFinder).dx,
      greaterThan(tester.getCenter(settingsToggleFinder).dx),
    );

    // Return to CalculatorScreen and verify DisplayPanel switched back to dark surface (not white)
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    final displayContainer = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(DisplayPanel),
            matching: find.byType(Container),
          ),
        )
        .firstWhere((c) {
      final d = c.decoration;
      return d is BoxDecoration && d.borderRadius == BorderRadius.circular(12);
    });
    expect((displayContainer.decoration as BoxDecoration).color, const Color(0xFF1E1E1E));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved results bar fills space above expression and scrolls older bills above',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final screenContext = tester.element(find.byType(CalculatorScreen));
    final calc = Provider.of<CalculatorProvider>(screenContext, listen: false);
    calc.allClear();
    await tester.pump();

    for (final expr in ['11+1', '22+2', '33+3', '44+4', '55+5', '66+6', '77+7', '88+8']) {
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
    expect((await HistoryRepository.instance.getAll()).length, 8);
    expect(find.text('= 12'), findsNothing);
    final viewportFinder = find.byKey(const Key('saved_results_viewport'));
    final scrollViewFinder = find.byKey(const Key('saved_results_scroll'));
    expect(viewportFinder, findsOneWidget);
    expect(scrollViewFinder, findsOneWidget);
    expect(find.byKey(const Key('display_section_divider')), findsNothing);
    expect(
      tester.getBottomLeft(viewportFinder).dy,
      lessThan(tester.getTopLeft(find.byType(TextField).first).dy),
    );

    final scrollWidget = tester.widget<SingleChildScrollView>(scrollViewFinder);
    final controller = scrollWidget.controller!;
    expect(controller.position.maxScrollExtent, greaterThan(0));

    // Latest 5 bills stack chronologically with newest ('= 96') at the bottom
    expect(
      tester.getTopLeft(find.text('= 72')).dy,
      lessThan(tester.getTopLeft(find.text('= 84')).dy),
    );
    expect(
      tester.getTopLeft(find.text('= 84')).dy,
      lessThan(tester.getTopLeft(find.text('= 96')).dy),
    );

    // 5th most recent bill ('= 48') sits above the viewport until scrolled up
    final viewportTop = tester.getTopLeft(viewportFinder).dy;
    expect(tester.getBottomLeft(find.text('= 48')).dy, lessThanOrEqualTo(viewportTop + 1));

    await tester.drag(scrollViewFinder, const Offset(0, 220));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    expect(tester.getTopLeft(find.text('= 48')).dy, greaterThanOrEqualTo(viewportTop - 1));

    await tester.tap(find.text('= 48'));
    await tester.pumpAndSettle();
    expect(calc.expression, '44+4');
    expect(calc.result, '48');
    expect(tester.takeException(), isNull);
  });

  testWidgets('First saved results appear from top below Saved Results header on phone layout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    calc.allClear();
    await tester.pump();

    // 1st saved bill from empty state appears right below 'Saved Results' header at the top
    for (final ch in ['8', '0', '0', '+', '9', '0']) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
    }
    await calc.evaluate();
    await tester.pumpAndSettle();

    final headerBottom = tester.getBottomLeft(find.text('Saved Results')).dy;
    final firstResultTop = tester.getTopLeft(find.text('= 890')).dy;
    final firstResultBottom = tester.getBottomLeft(find.text('= 890')).dy;
    final viewportBottom =
        tester.getBottomLeft(find.byKey(const Key('saved_results_viewport'))).dy;
    expect(firstResultTop - headerBottom, lessThan(12));
    expect(viewportBottom - firstResultBottom, greaterThan(40));

    // 2nd saved bill stacks right below the 1st from the top downward
    calc.allClear();
    await tester.pump();
    for (final ch in ['1', '0', '+', '5']) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
    }
    await calc.evaluate();
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('= 890')).dy,
      lessThan(tester.getTopLeft(find.text('= 15')).dy),
    );
    expect(
      tester.getBottomLeft(find.text('= 15')).dy,
      lessThan(viewportBottom - 20),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved results area shrinks flexibly when expression wraps to 2-3 lines and shows ... over 3 lines',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    calc.allClear();
    await tester.pump();

    // Seed 5 saved bills so SavedResultsBar fills available space above expression
    for (final expr in ['10+1', '20+2', '30+3', '40+4', '50+5']) {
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
    calc.allClear();
    await tester.pumpAndSettle();

    calc.appendDigit('1');
    await tester.pumpAndSettle();
    final oneLineExprHeight = tester.getSize(find.byType(TextField).first).height;
    final initialSavedHeight = tester.getSize(find.byKey(const Key('saved_results_viewport'))).height;

    const multiLineExpr = '+20+30+40+50+60+70+80+90';
    for (final ch in multiLineExpr.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final grownExprHeight = tester.getSize(find.byType(TextField).first).height;
    final shrunkSavedHeight = tester.getSize(find.byKey(const Key('saved_results_viewport'))).height;
    expect(grownExprHeight, greaterThan(oneLineExprHeight));
    expect(shrunkSavedHeight, lessThan(initialSavedHeight));

    const overflowTail = '+100+200+300+400+500+600+700+800+900';
    for (final ch in overflowTail.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final cappedExprHeight = tester.getSize(find.byType(TextField).first).height;
    expect(cappedExprHeight, lessThanOrEqualTo(oneLineExprHeight * 3.2));
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('...') && (w.data ?? '').endsWith('900'),
      ),
      findsOneWidget,
    );

    // At least 4 saved results must remain visible inside the viewport above the 3-line expression
    final viewportRect = tester.getRect(find.byKey(const Key('saved_results_viewport')));
    int visibleSavedCount = 0;
    for (final resText in ['= 11', '= 22', '= 33', '= 44', '= 55']) {
      final f = find.text(resText);
      if (f.evaluate().isNotEmpty) {
        final rect = tester.getRect(f);
        if (rect.top >= viewportRect.top - 1 && rect.bottom <= viewportRect.bottom + 1) {
          visibleSavedCount++;
        }
      }
    }
    expect(visibleSavedCount, greaterThanOrEqualTo(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Long expression moves whole number to next line instead of splitting digits',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    calc.allClear();
    await tester.pump();

    const expr = '100+200+300+400+25+120';
    for (final ch in expr.split('')) {
      if (ch == '+') {
        calc.appendOperator('+');
      } else {
        calc.appendDigit(ch);
      }
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final exprTextWidget = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').replaceAll('\n', '') == expr,
      ),
    );
    final wrappedLines = (exprTextWidget.data ?? '').split('\n');
    expect(wrappedLines.length, greaterThanOrEqualTo(2));
    expect(wrappedLines.first.endsWith('+'), isTrue);
    expect(RegExp(r'^[0-9]').hasMatch(wrappedLines[1]), isTrue);
    expect(wrappedLines.last.contains('120'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Percentage button evaluates discount/ratio and auto-saves on =',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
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

  testWidgets('Language toggle switches calculator, history, and unit converter labels to Myanmar',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    expect(AppStrings.isMyanmar, isFalse);

    // Open Settings and toggle Language to မြန်မာ
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer_settings_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_language_toggle')));
    await tester.pumpAndSettle();
    expect(AppStrings.isMyanmar, isTrue);

    // Back to CalculatorScreen -> check Saved Results, View History tooltip, Paid
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('နောက်ဆုံးမှတ်တမ်း'), findsOneWidget);
    expect(find.byTooltip('မှတ်တမ်းကြည့်ရန်'), findsOneWidget);

    await tester.tap(find.text('1'));
    await tester.tap(find.text('00'));
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(find.text('ပေးငွေ'), findsOneWidget);

    // Open Sale History -> verify Myanmar titles, Today, Yesterday, weekdays, Total, sales, Clear All, Delete record
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await HistoryRepository.instance.insert(
      HistoryModel(expression: '50', result: '50', createdAt: yesterday),
    );
    expect(AppStrings.yesterday, 'မနေ့');
    expect(AppStrings.weekdayName(DateTime.monday), 'တနင်္လာနေ့');
    expect(AppStrings.weekdayName(DateTime.tuesday), 'အင်္ဂါနေ့');
    expect(AppStrings.weekdayName(DateTime.wednesday), 'ဗုဒ္ဓဟူးနေ့');
    expect(AppStrings.weekdayName(DateTime.thursday), 'ကြာသပတေးနေ့');
    expect(AppStrings.weekdayName(DateTime.friday), 'သောကြာနေ့');
    expect(AppStrings.weekdayName(DateTime.saturday), 'စနေနေ့');
    expect(AppStrings.weekdayName(DateTime.sunday), 'တနင်္ဂနွေနေ့');

    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('အရောင်းမှတ်တမ်း'), findsOneWidget);
    expect(find.byTooltip('မှတ်တမ်းအကုန်ဖျက်ရန်'), findsOneWidget);
    expect(find.textContaining('ယနေ့'), findsOneWidget);
    expect(find.textContaining('မနေ့'), findsOneWidget);
    expect(find.text('1 အရောင်း'), findsNWidgets(2));
    expect(find.text('စုစုပေါင်း: 100'), findsOneWidget);

    await tester.tap(find.text('စုစုပေါင်း: 100'));
    await tester.pumpAndSettle();
    expect(find.text('1 အရောင်း'), findsOneWidget);
    expect(find.text('စုစုပေါင်း: 100'), findsOneWidget);
    expect(find.byTooltip('မှတ်တမ်းဖျက်ရန်'), findsOneWidget);

    // Return to main screen and open Unit Converter -> verify Myanmar categories & units
    Navigator.of(tester.element(find.text('စုစုပေါင်း: 100'))).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unit converter'));
    await tester.pumpAndSettle();

    expect(find.text('အမျိုးအစားများ'), findsOneWidget);
    expect(find.text('အလေးချိန်'), findsOneWidget);
    expect(find.text('ငွေကြေး'), findsOneWidget);
    expect(find.text('ထုထည်'), findsOneWidget);
    expect(find.text('အတိုင်းအတာ'), findsOneWidget);
    expect(find.text('တခြား'), findsOneWidget);

    // Open Weight converter -> verify all 8 weight units in Myanmar
    await tester.tap(find.text('အလေးချိန်'));
    await tester.pumpAndSettle();
    final detailScrollable = find
        .descendant(
          of: find.byType(ConverterDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final unitLabel in [
      'မီလီဂရမ်',
      'ဂရမ်',
      'ကီလိုဂရမ်',
      'တန်',
      'အောင်စ',
      'ပေါင်',
      'ကျပ်သား',
      'ပိဿာ',
    ]) {
      await tester.scrollUntilVisible(
        find.text(unitLabel),
        180,
        scrollable: detailScrollable,
      );
      expect(find.text(unitLabel), findsOneWidget);
    }

    // Open Length converter -> verify Inch, Foot, Yard, Mile in Myanmar
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('အတိုင်းအတာ'));
    await tester.pumpAndSettle();
    final lengthScrollable = find
        .descendant(
          of: find.byType(ConverterDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final lengthLabel in ['လက်မ', 'ပေ', 'ကိုက်', 'မိုင်']) {
      await tester.scrollUntilVisible(
        find.text(lengthLabel),
        180,
        scrollable: lengthScrollable,
      );
      expect(find.text(lengthLabel), findsOneWidget);
    }

    // Switch back to Eng cleanly
    Navigator.of(tester.element(find.text('အတိုင်းအတာ'))).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer_settings_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_language_toggle')));
    await tester.pumpAndSettle();
    expect(AppStrings.isMyanmar, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pressing = re-saves the displayed sale if it was deleted from History',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    // 1. Save 100+200 = 300
    for (final label in ['1', '00', '+', '2', '00', '=']) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    expect(calc.recentSaved.length, 1);
    expect(calc.recentSaved.first.id, isNotNull);
    expect((await HistoryRepository.instance.getAll()).length, 1);

    // 2. Delete this sale inside History -> Date Sales Detail
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 sale'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();

    expect((await HistoryRepository.instance.getAll()).isEmpty, isTrue);

    // 3. Return to Calculator (still showing 100+200 = 300) and tap '=' again
    Navigator.of(tester.element(find.text('No sales for this date'))).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    expect(calc.expression, '100+200');
    expect(calc.recentSaved.isEmpty, isTrue);

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    expect(find.text('Bill Saved ✓'), findsOneWidget);
    final savedAfter = await HistoryRepository.instance.getAll();
    expect(savedAfter.length, 1);
    expect(savedAfter.first.expression, '100+200');
    expect(savedAfter.first.result, '300');
    expect(savedAfter.first.id, isNotNull);

    // 4. Even if deleted directly from DB and edited (+50 =), fallback inserts a new row
    await HistoryRepository.instance.deleteAll();
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0').last);
    await tester.tap(find.text('='));
    await tester.pumpAndSettle();

    final savedAfterEdit = await HistoryRepository.instance.getAll();
    expect(savedAfterEdit.length, 1);
    expect(savedAfterEdit.first.result, '350');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pressing = removes trailing operator before saving to history',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    final calc = tester.element(find.byType(CalculatorScreen)).read<CalculatorProvider>();
    calc.allClear();
    await tester.pump();

    for (final label in ['8', '0', '+', '9', '0', '+', '=']) {
      await tester.tap(label == '0' ? find.text('0').last : find.text(label));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(calc.expression, '80+90');
    expect(calc.result, '170');
    expect(calc.recentSaved.first.expression, '80+90');

    final rows = await HistoryRepository.instance.getAll();
    expect(rows.length, 1);
    expect(rows.first.expression, '80+90');
    expect(rows.first.result, '170');

    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 sale'));
    await tester.pumpAndSettle();

    expect(find.text('80+90 '), findsOneWidget);
    expect(find.textContaining('80+90+'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sale History calendar search pins searched date on top above recent days',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 12);
    final yesterday = today.subtract(const Duration(days: 1));
    final olderDate = today.subtract(const Duration(days: 4));

    await HistoryRepository.instance.insertBatch([
      HistoryModel(expression: '300', result: '300', createdAt: today),
      HistoryModel(expression: '200', result: '200', createdAt: yesterday),
      HistoryModel(expression: '100', result: '100', createdAt: olderDate),
    ]);

    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    // Initially ordered most recent first: Today (300) -> Yesterday (200) -> olderDate (100)
    expect(
      tester.getTopLeft(find.text('Total: 300')).dy,
      lessThan(tester.getTopLeft(find.text('Total: 200')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Total: 200')).dy,
      lessThan(tester.getTopLeft(find.text('Total: 100')).dy),
    );

    // Open compact calendar date picker from AppBar
    final calendarBtn = find.byKey(const Key('history_date_search_button'));
    expect(calendarBtn, findsOneWidget);
    await tester.tap(calendarBtn);
    await tester.pumpAndSettle();

    final pickerFinder = find.byKey(const Key('compact_date_picker_box'));
    expect(pickerFinder, findsOneWidget);
    final pickerSize = tester.getSize(pickerFinder);
    expect(pickerSize.width, lessThanOrEqualTo(300));
    expect(pickerSize.height, lessThan(400));

    if (olderDate.month != today.month) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${olderDate.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Searched date (Total: 100) now appears on top, followed by most recent days (300 -> 200)
    expect(
      tester.getTopLeft(find.text('Total: 100')).dy,
      lessThan(tester.getTopLeft(find.text('Total: 300')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Total: 300')).dy,
      lessThan(tester.getTopLeft(find.text('Total: 200')).dy),
    );

    // Clearing the searched date restores normal descending order
    await tester.tap(find.byKey(const Key('clear_date_search')));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Total: 300')).dy,
      lessThan(tester.getTopLeft(find.text('Total: 100')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Holding DEL continuously deletes characters until released',
      (WidgetTester tester) async {
    await HistoryRepository.instance.deleteAll();
    await tester.pumpWidget(const ShopCalculatorApp());
    await tester.pumpAndSettle();

    // Enter '12345678'
    for (final digit in ['1', '2', '3', '4', '5', '6', '7', '8']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    final delFinder = find.byKey(const Key('del_button'));
    String exprText() => Provider.of<CalculatorProvider>(
          tester.element(delFinder),
          listen: false,
        ).expression;
    expect(exprText(), '12345678');

    // Single tap removes exactly one character
    await tester.tap(delFinder);
    await tester.pump();
    expect(exprText(), '1234567');

    // Press and hold removes multiple characters continuously
    final gesture = await tester.press(delFinder);
    await tester.pump(const Duration(milliseconds: 520));
    // 300ms hold delay triggers first repeat + 3 more at 70ms (300, 370, 440, 510) => 4 deletes -> '123'
    expect(exprText(), '123');

    await gesture.up();
    await tester.pumpAndSettle();
    // Releasing must NOT fire an extra duplicate tap
    expect(exprText(), '123');

    // Holding past empty safely stops at empty / 0 without exceptions
    final gesture2 = await tester.press(delFinder);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture2.up();
    await tester.pumpAndSettle();
    expect(exprText(), '');
    expect(tester.takeException(), isNull);
  });
}
