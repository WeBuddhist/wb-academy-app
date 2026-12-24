import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

void main() {
  Future<void> openApp(
    WidgetTester tester,
    String version, {
    Future<bool> Function(Uri server)? checkServer,
  }) async {
    await tester.pumpWidget(
      WbAcademyApp(
        settings: AppSettings.forVersion(version),
        checkServer: checkServer ?? (_) async => true,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('learners see the app name and nothing about servers', (
    tester,
  ) async {
    var checks = 0;
    await openApp(
      tester,
      'production',
      checkServer: (_) async {
        checks++;
        return true;
      },
    );

    expect(find.text('WB Academy'), findsOneWidget);
    expect(find.textContaining('Server'), findsNothing);
    expect(find.textContaining('http'), findsNothing);
    expect(checks, 0);
  });

  testWidgets('testers see that they are on staging', (tester) async {
    await openApp(tester, 'staging');

    expect(find.text('WB Academy Staging'), findsOneWidget);
    expect(find.text('Server connected'), findsOneWidget);
  });

  testWidgets('developers can start the local server and check again', (
    tester,
  ) async {
    var running = false;
    await openApp(tester, 'local', checkServer: (_) async => running);
    expect(find.text('Server not reachable'), findsOneWidget);

    running = true;
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();

    expect(find.text('Server connected'), findsOneWidget);
  });

  testWidgets('fits a small phone with very large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await openApp(tester, 'staging');

    expect(tester.takeException(), isNull);
  });
}
