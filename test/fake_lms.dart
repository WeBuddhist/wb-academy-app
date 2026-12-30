import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A stand-in for the Open edX server.
///
/// The app runs unchanged. Whichever server it asks for, its connections end
/// up here, so a test sees the app's real requests and never the internet.
class FakeLms extends HttpOverrides {
  FakeLms._(this._server) {
    _server.listen((request) {
      // An idle connection would outlive the test that made it.
      request.response.persistentConnection = false;
      activity++;
      unanswered++;
      request.response.done.whenComplete(() {
        activity++;
        unanswered--;
      }).ignore();
      answer(request);
    });
  }

  /// Starts a healthy server that stops when the test ends. Call from `setUp`.
  static Future<FakeLms> start() async {
    final lms = FakeLms._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    unanswered = heldBack = 0;
    final before = HttpOverrides.current;
    HttpOverrides.global = lms;
    addTearDown(() {
      HttpOverrides.global = before;
      return lms._server.close(force: true);
    });
    return lms;
  }

  /// Goes up whenever the app connects, asks or gets its answer, so that a test
  /// can tell when it is quiet.
  static int activity = 0;

  /// How many requests still wait for their answer.
  static int unanswered = 0;

  /// How many of them a test holds back on purpose.
  static int heldBack = 0;

  /// Holds back an answer until [release] completes, if there is one.
  static Future<void> holdBack(Completer<void>? release) async {
    if (release == null || release.isCompleted) return;
    heldBack++;
    await release.future;
    heldBack--;
  }

  final HttpServer _server;

  /// Whether the app can connect at all.
  bool online = true;

  /// The servers the app connected to, such as `https://staging.sherab.org`.
  final connections = <String>[];

  /// How the server answers. Replace it to make the server misbehave.
  void Function(HttpRequest request) answer = (request) {
    request.response.statusCode = request.uri.path == '/heartbeat'
        ? HttpStatus.ok
        : HttpStatus.notFound;
    request.response.close();
  };

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..findProxy = null
      ..connectionFactory = (url, proxyHost, proxyPort) async {
        activity++;
        connections.add(url.origin);
        if (!online) throw const SocketException('The fake LMS is offline');
        return Socket.startConnect(_server.address, _server.port);
      };
  }
}
