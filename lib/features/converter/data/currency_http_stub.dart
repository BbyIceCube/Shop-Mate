/// Fallback HTTP stub on platforms without dart:io.
Future<String?> fetchUrlText(String url, {Duration timeout = const Duration(seconds: 8)}) async {
  return null;
}
