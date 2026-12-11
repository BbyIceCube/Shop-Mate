import '../utils/format_number.dart';

/// Pure, stateless arithmetic calculation engine.
/// Safely evaluates math expressions using standard operator precedence (× ÷ before + -).
/// Never throws exceptions; returns human-readable status on arithmetic issues.
class CalculatorEngine {
  CalculatorEngine._();

  /// Evaluates the expression string and returns the formatted result.
  static String evaluate(String expression) {
    if (expression.trim().isEmpty) return "0";

    // 1. Normalize operators
    String sanitized = expression
        .replaceAll(' ', '')
        .replaceAll('*', '×')
        .replaceAll('/', '÷');

    // 2. Trim trailing operators (e.g. "150 + 200 +" -> "150 + 200")
    sanitized = trimTrailingOperators(sanitized);
    if (sanitized.isEmpty) return "0";

    // 3. Tokenize into numbers and operators
    final tokens = _tokenize(sanitized);
    if (tokens.isEmpty) return "0";

    try {
      // 4. Evaluate respecting precedence
      final double computed = _evaluateTokens(tokens);
      if (computed.isNaN) return "Error";
      if (computed.isInfinite) return "Cannot divide by zero";

      // 5. Cleanly format with commas and no trailing .0
      return FormatNumber.format(computed);
    } catch (e) {
      if (e is UnsupportedError) {
        return e.message ?? "Error";
      }
      return "Error";
    }
  }

  /// Strips trailing incomplete operators or decimal points (`+`, `-`, `×`, `÷`, `.`).
  static String trimTrailingOperators(String expr) {
    var result = expr.trim();
    while (result.isNotEmpty) {
      final lastChar = result[result.length - 1];
      if (lastChar == '+' ||
          lastChar == '-' ||
          lastChar == '×' ||
          lastChar == '÷' ||
          lastChar == '*' ||
          lastChar == '/' ||
          lastChar == '.') {
        result = result.substring(0, result.length - 1);
      } else {
        break;
      }
    }
    return result;
  }

  /// Tokenizes expression string into a sequence of numbers and operator strings.
  static List<String> _tokenize(String expr) {
    final List<String> tokens = [];
    final StringBuffer currentNumber = StringBuffer();

    for (int i = 0; i < expr.length; i++) {
      final char = expr[i];

      // Handle leading or unary minus (e.g. "-5 + 3" or "10 × -2")
      if (char == '-') {
        final bool isUnary = i == 0 ||
            tokens.isEmpty && currentNumber.isEmpty ||
            (currentNumber.isEmpty && (tokens.isNotEmpty && _isOperator(tokens.last)));

        if (isUnary) {
          currentNumber.write(char);
          continue;
        }
      }

      if (_isOperator(char)) {
        if (currentNumber.isNotEmpty) {
          tokens.add(currentNumber.toString());
          currentNumber.clear();
        }
        tokens.add(char);
      } else {
        if (currentNumber.toString().endsWith('%') && char != '%') {
          tokens.add(currentNumber.toString());
          tokens.add('×');
          currentNumber.clear();
        }
        currentNumber.write(char);
      }
    }

    if (currentNumber.isNotEmpty) {
      tokens.add(currentNumber.toString());
    }

    return tokens;
  }

  static bool _isOperator(String token) {
    return token == '+' || token == '-' || token == '×' || token == '÷';
  }

  static double _parseOperand(String token) {
    if (token.endsWith('%')) {
      final base = double.tryParse(token.substring(0, token.length - 1));
      if (base == null) {
        throw UnsupportedError("Invalid expression");
      }
      return base / 100.0;
    }
    final value = double.tryParse(token);
    if (value == null) {
      throw UnsupportedError("Invalid expression");
    }
    return value;
  }

  /// Evaluates token list respecting standard precedence (×, ÷ before +, -).
  static double _evaluateTokens(List<String> tokens) {
    if (tokens.isEmpty) return 0.0;

    // First pass: Handle multiplication (×) and division (÷) left to right
    final List<String> pass1 = [];
    int i = 0;
    while (i < tokens.length) {
      final token = tokens[i];

      if (token == '×' || token == '÷') {
        if (pass1.isEmpty || i + 1 >= tokens.length) {
          throw UnsupportedError("Invalid expression");
        }

        final double left = _parseOperand(pass1.removeLast());
        final double right = _parseOperand(tokens[i + 1]);

        if (token == '÷') {
          if (right == 0.0) {
            throw UnsupportedError("Cannot divide by zero");
          }
          pass1.add((left / right).toString());
        } else {
          pass1.add((left * right).toString());
        }
        i += 2; // skip operator and right operand
      } else {
        pass1.add(token);
        i++;
      }
    }

    // Second pass: Handle addition (+) and subtraction (-) left to right
    if (pass1.isEmpty) return 0.0;
    double result = _parseOperand(pass1[0]);

    int j = 1;
    while (j < pass1.length) {
      final op = pass1[j];
      if (j + 1 >= pass1.length) break;

      final rawNext = pass1[j + 1];
      final double nextVal;
      if (rawNext.endsWith('%')) {
        final pct = double.tryParse(rawNext.substring(0, rawNext.length - 1));
        if (pct == null) {
          throw UnsupportedError("Invalid expression");
        }
        nextVal = result * (pct / 100.0);
      } else {
        nextVal = _parseOperand(rawNext);
      }

      if (op == '+') {
        result += nextVal;
      } else if (op == '-') {
        result -= nextVal;
      }
      j += 2;
    }

    return result;
  }
}
