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
    final topColor = _shiftLightness(widget.backgroundColor, 0.06);
    final bottomColor = _shiftLightness(widget.backgroundColor, -0.05);
    final isVibrant = widget.backgroundColor.computeLuminance() > 0.15;

    return Expanded(
      flex: widget.flex,
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: AnimatedScale(
          scale: _isPressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _isPressed ? [bottomColor, topColor] : [topColor, bottomColor],
              ),
              border: Border.all(
                color: isVibrant
                    ? Colors.white.withAlpha(55)
                    : AppColors.highlightBorder,
                width: 1.0,
              ),
              boxShadow: _isPressed
                  ? const []
                  : [
                      BoxShadow(
                        color: isVibrant
                            ? widget.backgroundColor.withAlpha(55)
                            : AppColors.shadowColorLight,
                        blurRadius: isVibrant ? 10 : 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: widget.onTap,
                onLongPress: widget.onLongPress,
                onTapDown: (_) => _setPressed(true),
                onTapUp: (_) => _setPressed(false),
                onTapCancel: () => _setPressed(false),
                borderRadius: BorderRadius.circular(20),
                splashColor: Colors.white.withAlpha(50),
                highlightColor: Colors.white.withAlpha(28),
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
                              letterSpacing: 0.5,
                            ),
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
