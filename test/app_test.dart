import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import 'fake_lms.dart';

void main() {
  late FakeLms lms;

  setUp(() async => lms = await FakeLms.start());

  Future<void> openApp(WidgetTester tester, String version) async {
    startApp(AppSettings.forVersion(version));
    await tester.pump(Duration.zero);
  }

  /// Gives the app and the fake server real time to talk until [text] shows.
  Future<void> waitFor(WidgetTester tester, String text) async {
    for (var i = 0; i < 500 && find.text(text).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(find.text(text), findsOneWidget);
  }

  testWidgets('learners see the app name and nothing about servers', (
    tester,
  ) async {
    await openApp(tester, 'production');

    expect(find.text('WB Academy'), findsOneWidget);
    expect(
      find.textContaining(RegExp('server', caseSensitive: false)),
      findsNothing,
    );
    expect(find.textContaining('http'), findsNothing);
    expect(lms.connections, isEmpty);
  });

  testWidgets('testers see that they are on staging', (tester) async {
    await openApp(tester, 'staging');

    expect(find.text('WB Academy Staging'), findsOneWidget);
    await waitFor(tester, 'Server connected');
    expect(lms.connections, ['https://staging.sherab.org']);
  });

  testWidgets('developers can start the local server and check again', (
    tester,
  ) async {
    lms.online = false;
    await openApp(tester, 'local');
    await waitFor(tester, 'Server not reachable');

    lms.online = true;
    await tester.tap(find.text('Check again'));
    await waitFor(tester, 'Server connected');

    expect(lms.connections.toSet(), {'http://local.openedx.io:8000'});
  });

  testWidgets('a server with problems is not reachable', (tester) async {
    lms.answer = (request) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      request.response.close();
    };

    await openApp(tester, 'staging');

    await waitFor(tester, 'Server not reachable');
  });

  testWidgets('a server that never answers is not reachable', (tester) async {
    lms.answer = (request) {};
    await openApp(tester, 'staging');
    // Real time for the request to arrive, then the app's own time limit.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    expect(find.text('Checking the server…'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));

    await waitFor(tester, 'Server not reachable');
  });

  testWidgets('a server that stalls after answering does not hang the check', (
    tester,
  ) async {
    lms.answer = (request) {
      request.response
        ..contentLength = 100
        ..write('{')
        ..flush();
    };

    await openApp(tester, 'staging');

    await waitFor(tester, 'Server connected');
  });

  /// Sends the app on to the same server without encryption, where it is healthy.
  void redirectToHttp(HttpRequest request) {
    final response = request.response;
    if (request.uri.path == '/heartbeat') {
      final host = request.headers.host!;
      response.redirect(Uri.parse('http://$host/unencrypted'));
    } else {
      response.close();
    }
  }

  testWidgets('staging refuses an unencrypted connection', (tester) async {
    lms.answer = redirectToHttp;

    await openApp(tester, 'staging');

    await waitFor(tester, 'Server not reachable');
    expect(lms.connections, ['https://staging.sherab.org']);
  });

  testWidgets('no code in the learners\' app can connect unencrypted', (
    tester,
  ) async {
    await openApp(tester, 'production');

    await tester.runAsync(() async {
      final client = HttpClient();
      addTearDown(client.close);
      await expectLater(
        client.getUrl(Uri.parse('http://webuddhistacademy.com/image.png')),
        throwsA(isA<HttpException>()),
      );
    });

    expect(lms.connections, isEmpty);
  });

  testWidgets('fits a small phone with very large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await openApp(tester, 'staging');
    await waitFor(tester, 'Server connected');

    expect(tester.takeException(), isNull);
  });
}
