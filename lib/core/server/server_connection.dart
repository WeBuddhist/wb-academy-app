import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../l10n/texts.dart';
import '../problem.dart';
import 'patient_client.dart';

/// Why the server's answer can't be used.
enum ServerFailure implements Problem {
  /// The server couldn't be reached, or was silent for too long.
  offline,

  /// The learner's sign-in has ended.
  signedOut,

  /// The learner is signed in, but may not do this.
  notAllowed,

  /// The server has nothing at this address.
  notFound,

  /// Anything else, such as a mistake on the server.
  other;

  @override
  String explain(Texts texts) => switch (this) {
    offline => texts.coreErrorSlowOrNoInternetConnection,
    signedOut || notAllowed || notFound || other => texts.coreErrorUnknownError,
  };
}

class ServerAnswer {
  const ServerAnswer(this.status, this.text, {this.cookies = const []});

  final int status;

  /// All of it, as it came.
  final String text;

  /// Those that the server set, as it wrote them.
  final List<String> cookies;

  /// The answer's JSON, or null if it is something else, such as the sign-in
  /// page of a hotel's Wi-Fi.
  Object? get json {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// Sends single requests to the Open edX at [server].
class ServerConnection {
  ServerConnection(this.server, {required this.language});

  final Uri server;

  /// Says which language the server should answer in, such as `zh-HK`.
  final String Function() language;

  final _client = PatientClient();

  /// Sends either a [form] or some [json], if anything.
  ///
  /// Throws [ServerFailure.offline] if no complete answer comes.
  Future<ServerAnswer> send(
    String method,
    String path, {
    Map<String, String> headers = const {},
    Map<String, String>? form,
    Object? json,
  }) async {
    try {
      final (:status, headers: received, :bytes) = await _client.send(
        method,
        server.resolve(path),
        prepare: (request) {
          request.headers.set(HttpHeaders.acceptLanguageHeader, language());
          headers.forEach(request.headers.set);
          final (kind, text) = switch ((form, json)) {
            (final form?, _) => (
              'x-www-form-urlencoded',
              Uri(queryParameters: form).query,
            ),
            (_, final json?) => ('json', jsonEncode(json)),
            _ => (null, ''),
          };
          if (kind == null) return;
          final body = utf8.encode(text);
          request.headers.contentType = ContentType(
            'application',
            kind,
            charset: 'utf-8',
          );
          // Without its length, Open edX sees nothing in it.
          request.contentLength = body.length;
          request.add(body);
        },
      );
      return ServerAnswer(
        status,
        utf8.decode(bytes),
        cookies: received[HttpHeaders.setCookieHeader] ?? const [],
      );
    } on TimeoutException {
      throw ServerFailure.offline;
    } on IOException {
      throw ServerFailure.offline;
    } on FormatException {
      // Not text at all.
      throw ServerFailure.other;
    }
  }
}
