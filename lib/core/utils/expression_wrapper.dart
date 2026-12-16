import 'package:flutter/painting.dart';

/// Splits [expr] into atomic `<number><optional %><optional operator>` chunks
/// so wrapped lines move whole numbers onto the next line rather than splitting digits.
List<String> tokenizeExpressionForWrapping(String expr) {
  final tokens = <String>[];
  final buf = StringBuffer();
  for (int i = 0; i < expr.length; i++) {
    final ch = expr[i];
    final isBinaryOp = (ch == '+' || ch == '-' || ch == '×' || ch == '÷') && i > 0;
    if (isBinaryOp) {
      final prev = expr[i - 1];
      final prevIsOp = prev == '+' || prev == '-' || prev == '×' || prev == '÷';
      if (!prevIsOp) {
        buf.write(ch);
        tokens.add(buf.toString());
        buf.clear();
        continue;
      }
    }
    buf.write(ch);
  }
  if (buf.isNotEmpty) {
    tokens.add(buf.toString());
  }
  return tokens;
}

/// Wraps [expr] at token boundaries onto lines fitting [maxWidth], capping at
/// [maxLines] lines and prefixing `...` to the first visible line on overflow.
String wrapExpressionForDisplay({
  required String expr,
  required TextStyle style,
  required StrutStyle strutStyle,
  required double maxWidth,
  required TextScaler textScaler,
  int maxLines = 3,
}) {
  final measureWidth = maxWidth - 3.0;
  if (expr.isEmpty || measureWidth <= 0) return expr;

  final tp = TextPainter(
    textDirection: TextDirection.ltr,
    strutStyle: strutStyle,
    textScaler: textScaler,
  );

  double measure(String s) {
    tp.text = TextSpan(text: s, style: style);
    tp.layout();
    return tp.width;
  }

  final lines = <String>[];
  var current = '';
  for (final token in tokenizeExpressionForWrapping(expr)) {
    final candidate = '$current$token';
    if (current.isNotEmpty && measure(candidate) > measureWidth) {
      lines.add(current);
      current = '';
    }
    if (current.isEmpty && measure(token) > measureWidth) {
      for (int i = 0; i < token.length; i++) {
        final ch = token[i];
        if (current.isNotEmpty && measure('$current$ch') > measureWidth) {
          lines.add(current);
          current = ch;
        } else {
          current = '$current$ch';
        }
      }
    } else {
      current = '$current$token';
    }
  }
  if (current.isNotEmpty) {
    lines.add(current);
  }

  if (lines.length <= maxLines) {
    return lines.join('\n');
  }

  final visible = lines.sublist(lines.length - maxLines);
  var first = visible[0];
  if (measure('...$first') > measureWidth) {
    int cut = 1;
    while (cut < first.length && measure('...${first.substring(cut)}') > measureWidth) {
      cut++;
    }
    first = first.substring(cut);
  }
  visible[0] = '...$first';
  return visible.join('\n');
}
