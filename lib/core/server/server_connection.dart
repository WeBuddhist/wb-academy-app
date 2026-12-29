import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../l10n/texts.dart';
import '../problem.dart';

/// Why the server's answer can't be used.
enum ServerFailure implements Problem {
  /// The server couldn't be reached, or took too long.
  offline,

  /// The learner's sign-in has ended.
  signedOut,

  /// The learner is signed in, but may not do this.
  notAllowed,

  /// Anything else, such as a mistake on the server.
  other;

  @override
  String explain(Texts texts) => switch (this) {
    offline => texts.coreErrorSlowOrNoInternetConnection,
    signedOut || notAllowed || other => texts.coreErrorUnknownError,
  };
}

class ServerAnswer {
  const ServerAnswer(this.status, this._body);

  final int status;
  final String _body;

  /// The answer's JSON, or null if it is something else, such as the sign-in
  /// page of a hotel's Wi-Fi.
  Object? get json {
    try {
      return jsonDecode(_body);
    } on FormatException {
      return null;
    }
  }
}

/// Sends single requests to the Open edX at [server].
class ServerConnection {
  ServerConnection(this.server, {required this.language});

  static const _patience = Duration(seconds: 30);

  final Uri server;

  /// Says which language the server should answer in, such as `zh-HK`.
  final String Function() language;

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// Throws [ServerFailure.offline] if no complete answer comes.
  Future<ServerAnswer> send(
    String method,
    String path, {
    Map<String, String> headers = const {},
    Map<String, String>? form,
  }) async {
    HttpClientRequest? request;

    Future<ServerAnswer> exchange() async {
      final sent = request = await _client.openUrl(
        method,
        server.resolve(path),
      );
      sent.headers.set(HttpHeaders.acceptLanguageHeader, language());
      headers.forEach(sent.headers.set);
      if (form != null) {
        final body = utf8.encode(Uri(queryParameters: form).query);
        sent.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
          charset: 'utf-8',
        );
        // Without its length, Open edX sees an empty form.
        sent.contentLength = body.length;
        sent.add(body);
      }
      final response = await sent.close();
      return ServerAnswer(
        response.statusCode,
        await utf8.decodeStream(response),
      );
    }

    try {
      return await exchange().timeout(_patience);
    } on TimeoutException {
      request?.abort();
      throw ServerFailure.offline;
    } on IOException {
      throw ServerFailure.offline;
    } on FormatException {
      // Not text at all.
      throw ServerFailure.other;
    }
  }
}
