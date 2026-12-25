import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/settings/app_settings.dart';
import 'package:wb_academy/trial/course_player.dart';
import 'package:wb_academy/trial/course_video_player.dart';
import 'package:wb_academy/trial/trial_app.dart';
import 'package:wb_academy/trial/youtube_player.dart';

import '../test/trial/fake_open_edx.dart';

/// Runs the video trial with this phone's real video player, against a pretend
/// Open edX on the phone itself:
///
///     flutter test integration_test/video_trial_test.dart --flavor local
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late HttpServer server;
  late FakeOpenEdx openEdx;
  late Directory folder;
  late CoursePlayer player;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    openEdx = FakeOpenEdx(
      Uri.parse('http://local.openedx.io:${server.port}'),
      media: (name) async => Uint8List.sublistView(
        await rootBundle.load('test/trial/media/$name'),
      ),
    );
    server.listen(openEdx.answer);
    folder = Directory.systemTemp.createTempSync('video trial');
    addTearDown(() => server.close(force: true));
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  Playback playback() => player.playback.value;

  Future<void> waitUntil(
    WidgetTester tester,
    bool Function() done,
    String what,
  ) async {
    for (var i = 0; i < 150 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (done()) return;
    final Playback(:position, :duration, :isPlaying, :problem) = playback();
    fail(
      'Waited too long for: $what. It is at $position of $duration, '
      'playing: $isPlaying, problem: $problem. '
      'The player asked for ${openEdx.mediaRequests}',
    );
  }

  Future<void> waitFor(WidgetTester tester, String text) => waitUntil(
    tester,
    () => find.text(text).evaluate().isNotEmpty,
    'the text $text',
  );

  Future<void> openCourse(WidgetTester tester) async {
    startVideoTrial(
      AppSettings.forVersion('local', localServer: '${openEdx.address}'),
      newPlayer: (source) => player = source.isYouTube
          ? YouTubePlayer(appId: 'org.webuddhist.academy.local')
          : CourseVideoPlayer(),
      folder: folder,
    );
    player = CourseVideoPlayer();
    addTearDown(player.dispose);
    await waitFor(tester, 'Sign in');
    await tester.enterText(find.byType(TextField).first, 'tashi');
    await tester.enterText(find.byType(TextField).last, 'correct horse');
    // The phone's keyboard can cover the button.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await waitFor(tester, 'Meditation');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meditation'));
    await waitFor(tester, 'Talk');
    await tester.pumpAndSettle();
  }

  Future<void> reach(WidgetTester tester, int seconds) => waitUntil(
    tester,
    () => playback().position >= Duration(seconds: seconds),
    'second $seconds',
  );

  Future<void> openVideo(WidgetTester tester, String title) async {
    await tester.tap(find.text(title));
    await waitUntil(tester, () => playback().duration != null, 'the video');
    await reach(tester, 1);
  }

  Future<void> choose(WidgetTester tester, String menu, String choice) async {
    // The picture never settles, so give the menu its time.
    await tester.tap(find.byTooltip(menu));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(choice).last);
    await tester.pump(const Duration(seconds: 1));
  }

  void testVideo(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          // Before the folder goes, the screen must let go of it.
          await tester.pumpWidget(const SizedBox());
        }
      });

  testVideo('HLS plays, pauses, moves, and is complete at 80%', (tester) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    expect(playback().duration!.inSeconds, inInclusiveRange(19, 21));

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump(const Duration(seconds: 1));
    final paused = playback().position;
    await tester.pump(const Duration(seconds: 1));
    expect(playback().position, paused);
    expect(playback().isPlaying, isFalse);

    await tester.tap(find.byTooltip('Play'));
    await waitFor(tester, 'Rest.');
    await tester.tap(find.text('Rest.'));
    await reach(tester, 13);
    expect(openEdx.completionRequests, isEmpty);
    await waitFor(tester, 'Watched. The server agrees.');
    expect(playback().position.inSeconds, inInclusiveRange(16, 18));

    await waitUntil(tester, () => !playback().isPlaying, 'the end');
    expect(openEdx.completionRequests, hasLength(1));
    await tester.tap(find.byTooltip('Play'));
    await waitUntil(
      tester,
      () => playback().position.inSeconds == 2,
      'the start',
    );
  });

  testVideo('double speed is twice as fast, also after another source', (
    tester,
  ) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');

    Future<double> speed() async {
      final from = playback().position;
      final watch = Stopwatch()..start();
      await tester.pump(const Duration(seconds: 3));
      return (playback().position - from).inMilliseconds /
          watch.elapsedMilliseconds;
    }

    expect(await speed(), closeTo(1, 0.2));
    await choose(tester, 'Speed', '2.0x');
    expect(await speed(), closeTo(2, 0.3));
    await choose(tester, 'Source', 'MP4 mobile_low');
    await waitUntil(tester, () => playback().duration != null, 'the MP4');
    // Else the short video ends too soon.
    await player.seek(Duration.zero);
    await tester.pump(const Duration(seconds: 1));
    expect(await speed(), closeTo(2, 0.3));
  });

  testVideo('a chosen quality is what the player asks for', (tester) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    await choose(tester, 'Quality', '360p');
    // All of this short video is already on the phone, so open it again.
    await choose(tester, 'Source', 'MP4 mobile_low');
    openEdx.mediaRequests.clear();
    await choose(tester, 'Source', 'HLS');
    await waitUntil(tester, () => playback().duration != null, 'HLS again');
    await reach(tester, playback().position.inSeconds + 2);
    debugPrint('With 360p: ${openEdx.mediaRequests}');
    expect(
      openEdx.mediaRequests.where((it) => it.endsWith('.ts')).last,
      startsWith('talk_360p'),
    );
  });

  testVideo('full screen turns the phone, and the video plays on', (
    tester,
  ) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    bool isSideways() => tester.view.physicalSize.aspectRatio > 1;
    // An iPad doesn't let an app turn it.
    final turns = tester.view.physicalSize.aspectRatio < 0.6;
    await tester.tap(find.byTooltip('Full screen'));
    await waitUntil(
      tester,
      () => find.byType(AppBar).evaluate().isEmpty && isSideways() == turns,
      'full screen',
    );
    await reach(tester, playback().position.inSeconds + 2);

    await tester.tap(find.byTooltip('Leave full screen'));
    await waitUntil(
      tester,
      () => find.byType(AppBar).evaluate().isNotEmpty && !isSideways(),
      'the lesson',
    );
    await reach(tester, playback().position.inSeconds + 2);
    expect(playback().isPlaying, isTrue);
    expect(isSideways(), isFalse, reason: 'It must not turn back again.');
  });

  testVideo('a download plays without the server, from the last place', (
    tester,
  ) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    await player.seek(const Duration(seconds: 6));
    await reach(tester, 7);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Download Talk'));
    await waitFor(tester, 'On this phone');
    await server.close(force: true);

    await tester.tap(find.text('Talk'));
    await waitUntil(tester, () => playback().duration != null, 'the file');
    expect(playback().position.inSeconds, inInclusiveRange(6, 9));
    await reach(tester, 10);
  });

  testVideo('says why a video does not open, and can try again', (
    tester,
  ) async {
    await openCourse(tester);
    await server.close(force: true);
    await tester.tap(find.text('Chant'));
    await waitUntil(tester, () => playback().problem != null, 'the problem');
    // The screen can still be sliding in.
    await tester.pumpAndSettle();
    debugPrint('Without the server: ${playback().problem}');
    expect(playback().problem, isNot(contains('http')));

    server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      openEdx.address.port,
    );
    server.listen(openEdx.answer);
    await tester.tap(find.text('Try again'));
    await reach(tester, 1);
  });

  testVideo('a video stops when the learner leaves', (tester) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    openEdx.mediaRequests.clear();
    final stopped = playback().position;
    await tester.pump(const Duration(seconds: 2));

    expect(playback().position, stopped);
    expect(openEdx.mediaRequests, isEmpty);

    await tester.tap(find.text('Talk'));
    await waitUntil(tester, () => playback().duration != null, 'it again');
    expect(playback().position, greaterThanOrEqualTo(stopped));
    await reach(tester, stopped.inSeconds + 2);
  });

  testVideo('YouTube plays from the last place (needs internet)', (
    tester,
  ) async {
    if (folder.path.contains('CoreSimulator')) {
      return markTestSkipped(
        'YouTube never starts in an iPhone simulator, not even in Safari',
      );
    }
    await openCourse(tester);
    await openVideo(tester, 'Interview');
    // Big Buck Bunny is ten and a half minutes long.
    expect(playback().duration!.inMinutes, 10);
    await player.seek(const Duration(seconds: 60));
    await reach(tester, 62);
    await player.pause();
    await waitUntil(tester, () => !playback().isPlaying, 'a pause');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Interview'));
    await waitUntil(tester, () => playback().duration != null, 'YouTube again');
    expect(playback().position.inSeconds, inInclusiveRange(60, 64));
    await reach(tester, 65);
    expect(playback().isPlaying, isTrue);
  });

  // Last, because Android then shows the whole app in a small window.
  testVideo('a video plays on in the small window', (tester) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    // The phone needs a moment before its window can open.
    await tester.pump(const Duration(seconds: 1));
    if (!await player.openSmallWindow()) {
      return markTestSkipped('This phone has no small window');
    }
    await waitUntil(tester, () => playback().isInSmallWindow, 'the window');
    final from = playback().position;
    await tester.pump(const Duration(seconds: 3));

    expect(playback().isPlaying, isTrue);
    expect((playback().position - from).inSeconds, inInclusiveRange(2, 4));
    expect(
      find.byType(AppBar),
      Platform.isAndroid ? findsNothing : findsOneWidget,
    );
  });
}
