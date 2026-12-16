import 'package:web/web.dart' as web;

/// Browser localStorage persistence implementation using modern package:web
class WebStorage {
  static String? getItem(String key) => web.window.localStorage.getItem(key);

  static void setItem(String key, String value) {
    web.window.localStorage.setItem(key, value);
  }

  static void removeItem(String key) {
    web.window.localStorage.removeItem(key);
  }
}
