import 'dart:async';
import 'dart:io';

/// Sends requests, and gives up on one that takes too long.
class PatientClient {
  /// On staging, the server takes 45 seconds to say what is in the largest course.
  static const _patience = Duration(minutes: 1);

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// Asks [address], and returns what [read] makes of the answer. [prepare] can
  /// add to the request before it goes.
  ///
  /// Throws a [TimeoutException] if it takes too long, and an [IOException] if
  /// it doesn't work.
  Future<T> send<T>(
    String method,
    Uri address, {
    required Future<T> Function(HttpClientResponse answer) read,
    void Function(HttpClientRequest request)? prepare,
  }) async {
    HttpClientRequest? request;

    Future<T> exchange() async {
      final sent = request = await _client.openUrl(method, address);
      prepare?.call(sent);
      return read(await sent.close());
    }

    try {
      return await exchange().timeout(_patience);
    } on TimeoutException {
      request?.abort();
      rethrow;
    }
  }
}
