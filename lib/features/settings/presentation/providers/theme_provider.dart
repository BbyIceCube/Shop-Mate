import 'package:flutter/foundation.dart';
import '../../../../core/theme/app_colors.dart';

/// Manages the app's light/dark theme mode and keeps [AppColors.isLightMode] in sync.
class ThemeProvider extends ChangeNotifier {
  bool _isLightMode = false;

  bool get isLightMode => _isLightMode;

  void setLightMode(bool value) {
    if (_isLightMode == value) return;
    _isLightMode = value;
    AppColors.isLightMode = value;
    notifyListeners();
  }

  void toggleTheme() => setLightMode(!_isLightMode);
}
