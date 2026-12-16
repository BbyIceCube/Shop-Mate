import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable ergonomic calculator button with large touch target, tactile press feedback,
/// and optional hold-to-repeat support (used by DEL).
class CalculatorButton extends StatefulWidget {
  final String label;
  final Widget? customWidget;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool repeatOnHold;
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
    this.repeatOnHold = false,
    this.flex = 1,
    this.fontSize = 22,
    this.fontWeight = FontWeight.w500,
  });

  @override
  State<CalculatorButton> createState() => _CalculatorButtonState();
}

class _CalculatorButtonState extends State<CalculatorButton> {
  bool _isPressed = false;
  bool _didRepeat = false;
  Timer? _holdDelayTimer;
  Timer? _repeatTimer;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed && mounted) {
      setState(() => _isPressed = pressed);
    }
  }

  void _startHoldRepeat() {
    if (!widget.repeatOnHold) return;
    _stopRepeat(resetRepeatFlag: true);
    _holdDelayTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _didRepeat = true;
      widget.onTap();
      _repeatTimer = Timer.periodic(const Duration(milliseconds: 70), (_) {
        if (!mounted) {
          _stopRepeat();
          return;
        }
        widget.onTap();
      });
    });
  }

  void _stopRepeat({bool resetRepeatFlag = false}) {
    _holdDelayTimer?.cancel();
    _holdDelayTimer = null;
    _repeatTimer?.cancel();
    _repeatTimer = null;
    if (resetRepeatFlag) {
      _didRepeat = false;
    }
  }

  @override
  void dispose() {
    _stopRepeat(resetRepeatFlag: true);
    super.dispose();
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
        padding: const EdgeInsets.all(2.5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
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
              onTap: () {
                if (_didRepeat) {
                  _didRepeat = false;
                  return;
                }
                widget.onTap();
              },
              onLongPress: widget.repeatOnHold ? null : widget.onLongPress,
              onTapDown: (_) {
                _setPressed(true);
                _startHoldRepeat();
              },
              onTapUp: (_) {
                _stopRepeat();
                _setPressed(false);
              },
              onTapCancel: () {
                _stopRepeat(resetRepeatFlag: true);
                _setPressed(false);
              },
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
                            fontFeatures: const [FontFeature.tabularFigures()],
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
