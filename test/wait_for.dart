import 'package:flutter_test/flutter_test.dart';

/// Gives the app and the fake server real time to talk until [text] shows.
Future<void> waitFor(WidgetTester tester, String text) async {
  await waitUntil(tester, () => find.text(text).evaluate().isNotEmpty);
  expect(find.text(text), findsOneWidget);
}

/// Gives the app and the fake server real time to talk until [done].
///
/// Gives up quietly, so follow it with an `expect` that explains the failure.
Future<void> waitUntil(WidgetTester tester, bool Function() done) async {
  final waiting = Stopwatch()..start();
  while (!done() && waiting.elapsed < const Duration(seconds: 15)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}

/// Gives requests that are on their way time to be answered, for tests that
/// expect nothing to change.
Future<void> letRequestsFinish(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}
