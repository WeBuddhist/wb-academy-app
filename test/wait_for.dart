import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_lms.dart';
import 'pages_asking.dart';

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
/// expect nothing to change. One answer can lead to the next request, such as for
/// a picture, so this ends only when it has been quiet for a while.
///
/// It also waits while a page of the app is still asking, or a picture isn't ready
/// to show. The app can be reading or keeping an answer then, which the server
/// doesn't notice. While a test holds back an answer, only the quiet counts.
Future<void> letRequestsFinish(WidgetTester tester) async {
  final waiting = Stopwatch()..start();
  var before = FakeLms.activity;
  for (var quiet = 0; quiet < 20; quiet++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    final isWaiting =
        FakeLms.heldBack == 0 &&
        (FakeLms.unanswered > 0 ||
            PagesAsking.any ||
            PaintingBinding.instance.imageCache.pendingImageCount > 0);
    if (FakeLms.activity == before && !isWaiting) continue;
    before = FakeLms.activity;
    if (waiting.elapsed < const Duration(seconds: 15)) quiet = 0;
  }
}

/// Presses [finder] while a test holds back the answer. A button that turns
/// meanwhile never comes to rest, so this doesn't wait for that.
Future<void> tapWhileHeldBack(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await letRequestsFinish(tester);
  // For what closes, such as a window.
  await tester.pump(const Duration(seconds: 1));
}

/// Presses [finder], which opens something that the app asks the server about, and
/// waits until it is there.
Future<void> tapAndWait(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await letRequestsFinish(tester);
  await tester.pumpAndSettle();
}
