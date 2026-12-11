import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Reusable ergonomic calculator button with large touch target, tactile press scale, and ripple feedback.
class CalculatorButton extends StatefulWidget {
  final String label;
  final Widget? customWidget;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final int flex;
  final double fontSize;
  final FontWeight fontWeight;

  const CalculatorButton({
    super.key,
    required this.label,
    this.customWidget,
    required this.backgroundColor,
    required this.textColor,
    required this.onTap,
    this.onLongPress,
    this.flex = 1,
    this.fontSize = 22,
    this.fontWeight = FontWeight.w600,
  });

  @override
  State<CalculatorButton> createState() => _CalculatorButtonState();
}

class _CalculatorButtonState extends State<CalculatorButton> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  Color _shiftLightness(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = AppColors.isLightMode;
    final hsl = HSLColor.fromColor(widget.backgroundColor);
    final isLightSaturated = isLight && hsl.saturation > 0.45;
    final fillColor = _isPressed
        ? _shiftLightness(widget.backgroundColor, isLight ? -0.05 : 0.06)
        : widget.backgroundColor;
    final borderColor = isLight
        ? (isLightSaturated
            ? _shiftLightness(widget.backgroundColor, -0.12)
            : AppColors.keypadKeyBorder)
        : AppColors.keypadKeyBorder;

    return Expanded(
      flex: widget.flex,
      child: Padding(
        padding: const EdgeInsets.all(3.5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: widget.customWidget ??
                        Text(
                          widget.label,
                          style: TextStyle(
                            color: widget.textColor,
                            fontSize: widget.fontSize,
                            fontWeight: widget.fontWeight,
                          ),
                        ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
