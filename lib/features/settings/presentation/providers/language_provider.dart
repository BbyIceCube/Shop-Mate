import 'package:flutter/foundation.dart';
import '../../../../core/config/app_strings.dart';

/// Manages the active display language (`Eng` default vs `မြန်မာ`) and keeps [AppStrings.isMyanmar] in sync.
class LanguageProvider extends ChangeNotifier {
  bool _isMyanmar = false;

  bool get isMyanmar => _isMyanmar;

  void setMyanmar(bool value) {
    if (_isMyanmar == value) return;
    _isMyanmar = value;
    AppStrings.isMyanmar = value;
    notifyListeners();
  }

  void toggleLanguage() => setMyanmar(!_isMyanmar);
}
