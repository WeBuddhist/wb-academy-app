import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// What a server sent: all of it, as [bytes].
typedef WholeAnswer = ({int status, HttpHeaders headers, Uint8List bytes});

/// Sends requests, and gives up on a server that is silent for too long. A large
/// answer over a slow connection may take longer, as long as more of it comes.
class PatientClient {
  /// On staging, the server takes 45 seconds to say what is in the largest course.
  static const _patience = Duration(minutes: 1);

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// Asks [address]. [prepare] can add to the request before it goes.
  ///
  /// Throws a [TimeoutException] if nothing comes for too long, and an
  /// [IOException] if it doesn't work.
  Future<WholeAnswer> send(
    String method,
    Uri address, {
    void Function(HttpClientRequest request)? prepare,
  }) async {
    HttpClientRequest? request;

    Future<HttpClientResponse> ask() async {
      final sent = request = await _client.openUrl(method, address);
      prepare?.call(sent);
      return sent.close();
    }

    try {
      final answer = await ask().timeout(_patience);
      final bytes = BytesBuilder(copy: false);
      await answer.timeout(_patience).forEach(bytes.add);
      return (
        status: answer.statusCode,
        headers: answer.headers,
        bytes: bytes.takeBytes(),
      );
    } on TimeoutException {
      request?.abort();
      rethrow;
    }
  }
}
