import 'dart:io';

/// Whether the Open edX at [server] answers its health check.
Future<bool> isServerReachable(Uri server) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client.getUrl(server.resolve('/heartbeat'));
    final response = await request.close().timeout(const Duration(seconds: 10));
    return response.statusCode == HttpStatus.ok;
  } on Exception {
    return false;
  } finally {
    client.close(force: true);
  }
}
