import 'package:flutter_test/flutter_test.dart';
import 'package:shop_calculator/core/utils/format_number.dart';
import 'package:shop_calculator/features/calculator/domain/calculator_engine.dart';

void main() {
  group('FormatNumber Tests', () {
    test('formats whole numbers with commas and no trailing decimals', () {
      expect(FormatNumber.format(1500), '1,500');
      expect(FormatNumber.format(1000000), '1,000,000');
      expect(FormatNumber.format(42.0), '42');
    });

    test('formats decimal numbers without floating point noise', () {
      expect(FormatNumber.format(0.1 + 0.2), '0.3');
      expect(FormatNumber.format(1250.75), '1,250.75');
    });
  });

  group('CalculatorEngine Tests', () {
    test('basic arithmetic', () {
      expect(CalculatorEngine.evaluate('125 + 300'), '425');
      expect(CalculatorEngine.evaluate('1800 - 250'), '1,550');
      expect(CalculatorEngine.evaluate('400 × 3'), '1,200');
      expect(CalculatorEngine.evaluate('100 ÷ 4'), '25');
    });

    test('respects operator precedence (× ÷ before + -)', () {
      // 150 + (40 × 2) = 230
      expect(CalculatorEngine.evaluate('150 + 40 × 2'), '230');
      // (100 ÷ 2) - 10 = 40
      expect(CalculatorEngine.evaluate('100 ÷ 2 - 10'), '40');
      // 5 + 6 × 2 ÷ 3 = 5 + 4 = 9
      expect(CalculatorEngine.evaluate('5 + 6 × 2 ÷ 3'), '9');
    });

    test('handles trailing operators gracefully', () {
      expect(CalculatorEngine.evaluate('150 + 200 +'), '350');
      expect(CalculatorEngine.evaluate('500 ×'), '500');
    });

    test('protects against division by zero', () {
      expect(CalculatorEngine.evaluate('100 ÷ 0'), 'Cannot divide by zero');
      expect(CalculatorEngine.evaluate('50 + 10 ÷ 0'), 'Cannot divide by zero');
    });

    test('handles negative numbers', () {
      expect(CalculatorEngine.evaluate('-50 + 100'), '50');
      expect(CalculatorEngine.evaluate('200 - 250'), '-50');
    });

    test('handles decimals and large numbers', () {
      expect(CalculatorEngine.evaluate('12.5 × 4'), '50');
      expect(CalculatorEngine.evaluate('9999 × 9999'), '99,980,001');
    });

    test('handles percentage, discount, and tax calculations', () {
      expect(CalculatorEngine.evaluate('50%'), '0.5');
      expect(CalculatorEngine.evaluate('200 × 15%'), '30');
      expect(CalculatorEngine.evaluate('200 ÷ 50%'), '400');
      expect(CalculatorEngine.evaluate('1000 - 10%'), '900');
      expect(CalculatorEngine.evaluate('1000 + 5%'), '1,050');
      expect(CalculatorEngine.evaluate('200 ÷ 0%'), 'Cannot divide by zero');
    });

    test('handles empty, whitespace, and trailing decimal inputs safely', () {
      expect(CalculatorEngine.evaluate(''), '0');
      expect(CalculatorEngine.evaluate('   '), '0');
      expect(CalculatorEngine.evaluate('+'), '0');
      expect(CalculatorEngine.evaluate('125.'), '125');
      expect(CalculatorEngine.trimTrailingOperators('100+50×'), '100+50');
      expect(CalculatorEngine.trimTrailingOperators('100 + 50 ×'), '100 + 50 ');
    });

    test('handles asterisk/slash normalization and unary negative multiplication', () {
      expect(CalculatorEngine.evaluate('15 * 4 / 2'), '30');
      expect(CalculatorEngine.evaluate('10 × -2'), '-20');
      expect(CalculatorEngine.evaluate('50%200'), '100');
    });
  });
}
