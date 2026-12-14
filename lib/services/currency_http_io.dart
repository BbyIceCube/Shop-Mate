import 'dart:convert';
import 'dart:io';

/// Fetches JSON text from [url] using Dart's built-in [HttpClient].
Future<String?> fetchUrlText(String url, {Duration timeout = const Duration(seconds: 15)}) async {
  final client = HttpClient();
  client.connectionTimeout = timeout;
  try {
    final request = await client.getUrl(Uri.parse(url)).timeout(timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) {
      return null;
    }
    return await response.transform(utf8.decoder).join().timeout(timeout);
  } finally {
    client.close(force: true);
  }
}
