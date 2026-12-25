import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/settings/app_settings.dart';
import 'package:wb_academy/trial/course_player.dart';
import 'package:wb_academy/trial/trial_app.dart';

import '../fake_lms.dart';
import '../wait_for.dart';
import 'fake_open_edx.dart';
import 'fake_player.dart';

void main() {
  late FakeLms lms;
  late FakeOpenEdx openEdx;
  late List<FakePlayer> players;
  late Directory phone;

  setUp(() async {
    lms = await FakeLms.start();
    openEdx = FakeOpenEdx(Uri.parse('https://staging.sherab.org'));
    lms.answer = openEdx.answer;
    players = [];
    phone = Directory.systemTemp.createTempSync('video_trial');
    addTearDown(() => phone.deleteSync(recursive: true));
  });

  Future<void> openCourse(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    startVideoTrial(
      AppSettings.forVersion('staging'),
      newPlayer: (source) {
        players.add(FakePlayer(source));
        return players.last;
      },
      folder: phone,
    );
    await tester.pump(Duration.zero);
    await tester.enterText(find.byType(TextField).first, 'tashi@example.org');
    await tester.enterText(find.byType(TextField).last, 'correct horse');
    await tester.tap(find.text('Sign in'));
    // Each screen can still be sliding in.
    await waitFor(tester, 'Meditation');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meditation'));
    await waitFor(tester, 'Talk');
    await tester.pumpAndSettle();
  }

  Future<FakePlayer> openVideo(WidgetTester tester, String title) async {
    final before = players.length;
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await waitUntil(
      tester,
      () => players.length > before && players.last.calls.isNotEmpty,
    );
    return players.last;
  }

  /// Time for a request nobody should have sent.
  Future<void> letServerAnswer(WidgetTester tester) async {
    // A request takes a few steps, and the app only moves on when pumped.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('lists each video and how it can be played', (tester) async {
    await openCourse(tester);

    for (final (title, details) in [
      ('Talk', 'HLS, MP4 mobile_low. Transcripts: en, bo'),
      ('Chant', 'MP4 fallback. No transcripts'),
      ('Interview', 'YouTube. No transcripts'),
      ('Website video', 'Only on the website'),
    ]) {
      expect(find.text(title), findsOneWidget);
      expect(find.textContaining(details), findsOneWidget, reason: title);
    }
    // Other lessons are trial A.
    expect(find.text('Introduction'), findsNothing);
  });

  testWidgets('plays the best source, and stops when the learner leaves', (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    expect(player.calls, [
      'open https://staging.sherab.org/media/talk.m3u8 at 0',
    ]);
    await waitFor(tester, 'Welcome & sit down.');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(player.calls.last, 'dispose');
  });

  testWidgets('counts a video as watched once, at 80%', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    player.reach(15.9);
    await tester.pump();
    expect(find.text('Not watched yet'), findsOneWidget);
    expect(openEdx.completionRequests, isEmpty);

    player
      ..reach(16)
      ..reach(16.2);
    await waitFor(tester, 'Watched. The server agrees.');
    player
      ..reach(2)
      ..reach(19);
    await letServerAnswer(tester);

    expect(openEdx.completionRequests, [
      {
        'username': 'tashi',
        'course_key': courseId,
        'blocks': {block('video', 'talk'): 1.0},
      },
    ]);
  });

  testWidgets('a watched video is not sent again when it is opened again', (
    tester,
  ) async {
    await openCourse(tester);
    (await openVideo(tester, 'Talk')).reach(17);
    await waitFor(tester, 'Watched. The server agrees.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    (await openVideo(tester, 'Talk')).reach(18);
    await letServerAnswer(tester);

    expect(openEdx.completionRequests, hasLength(1));
  });

  testWidgets('says when a watched video could not be sent', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    lms.online = false;
    player.reach(17);

    await waitFor(tester, "Watched. Can't reach staging.sherab.org");
  });

  testWidgets("doesn't send a video the server has as complete", (
    tester,
  ) async {
    openEdx.completed.add(block('video', 'talk'));
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    expect(find.text('Was already complete'), findsOneWidget);
    player.reach(19);
    await letServerAnswer(tester);

    expect(openEdx.completionRequests, isEmpty);
  });

  /// The transcript line marked as the one being spoken.
  Finder spoken(String line) => find.ancestor(
    of: find.text(line),
    matching: find.byWidgetPredicate((it) => it is ListTile && it.selected),
  );

  testWidgets('the transcript follows the video, and leads it when tapped', (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    player.reach(7);
    await tester.pump();
    expect(spoken('Breathe in,\nbreathe out.'), findsOneWidget);
    expect(spoken('Welcome & sit down.'), findsNothing);

    await tester.tap(find.text('Rest.'));
    expect(player.calls.last, 'seek 12');
  });

  testWidgets('the learner chooses the language of the transcript', (
    tester,
  ) async {
    await openCourse(tester);
    await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    await tester.tap(find.text('bo'));

    await waitFor(tester, 'བཀྲ་ཤིས་བདེ་ལེགས།');
    expect(find.text('Welcome & sit down.'), findsNothing);
  });

  testWidgets('a video plays on when its transcript is not there', (
    tester,
  ) async {
    openEdx.hasTranscripts = false;
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');

    await waitFor(tester, "The transcript didn't load (404)");
    player.reach(17);
    await waitFor(tester, 'Watched. The server agrees.');
  });

  Future<void> choose(WidgetTester tester, String menu, String choice) async {
    await tester.tap(find.byTooltip(menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(choice));
    await tester.pumpAndSettle();
  }

  testWidgets('the learner changes the speed and the quality', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');

    await choose(tester, 'Speed', '1.5x');
    expect(player.calls.last, 'speed 1.5');
    await choose(tester, 'Quality', '360p');
    expect(player.calls.last, 'quality 360');
    await choose(tester, 'Quality', 'Auto');
    expect(player.calls.last, 'quality null');
  });

  testWidgets('one file has only one quality', (tester) async {
    await openCourse(tester);
    await openVideo(tester, 'Chant');

    expect(find.byTooltip('Speed'), findsOneWidget);
    expect(find.byTooltip('Quality'), findsNothing);
  });

  testWidgets('another source goes on from the same place', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    player.reach(9);
    await tester.pump();
    await choose(tester, 'Source', 'MP4 mobile_low');

    expect(
      player.calls.last,
      'open https://staging.sherab.org/media/talk.mp4 at 9',
    );
    expect(find.byTooltip('Quality'), findsNothing);
  });

  Future<void> leave(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('a video goes on from where the learner stopped', (tester) async {
    await openCourse(tester);
    (await openVideo(tester, 'Chant')).reach(9);
    await leave(tester);
    final again = await openVideo(tester, 'Chant');
    expect(again.calls.single, endsWith(' at 9'));
    await leave(tester);

    // Also after the app was closed.
    await tester.pumpWidget(const SizedBox());
    await openCourse(tester);
    final later = await openVideo(tester, 'Chant');
    expect(later.calls.single, endsWith(' at 9'));
  });

  testWidgets('the place is kept when the phone stops the app', (tester) async {
    await openCourse(tester);
    (await openVideo(tester, 'Chant')).reach(9);
    await tester.pump();

    // What is on the phone when the app is stopped without a goodbye.
    final left = {
      for (final file in phone.listSync().whereType<File>())
        file: file.readAsBytesSync(),
    };
    await tester.pumpWidget(const SizedBox());
    for (final file in phone.listSync()) {
      file.deleteSync();
    }
    left.forEach((file, bytes) => file.writeAsBytesSync(bytes));

    await openCourse(tester);
    final later = await openVideo(tester, 'Chant');
    expect(later.calls.single, endsWith(' at 9'));
  });

  testWidgets('a video watched to its end starts again', (tester) async {
    await openCourse(tester);
    (await openVideo(tester, 'Chant')).reach(20);
    await waitFor(tester, 'Watched. The server agrees.');
    await leave(tester);

    final again = await openVideo(tester, 'Chant');
    expect(again.calls.single, endsWith(' at 0'));
  });

  testWidgets('a downloaded video plays from the phone, without internet', (
    tester,
  ) async {
    await openCourse(tester);
    await tester.tap(find.byTooltip('Download Talk'));
    await waitFor(tester, 'On this phone');
    lms.online = false;
    final player = await openVideo(tester, 'Talk');

    final file = File.fromUri(Uri.parse(player.calls.single.split(' ')[1]));
    expect(file.path, startsWith(phone.path));
    expect(
      file.readAsBytesSync(),
      File('test/trial/media/talk.mp4').readAsBytesSync(),
    );
    await waitFor(tester, "Can't reach staging.sherab.org");
  });

  testWidgets('a removed download plays from the server again', (tester) async {
    await openCourse(tester);
    await tester.tap(find.byTooltip('Download Chant'));
    await waitFor(tester, 'On this phone');
    await tester.tap(find.byTooltip('Remove Chant'));
    await tester.pumpAndSettle();
    expect(find.text('On this phone'), findsNothing);

    final player = await openVideo(tester, 'Chant');
    expect(player.calls.single, contains('https://staging.sherab.org/media/'));
  });

  testWidgets('a download that breaks off is never played', (tester) async {
    openEdx.breaksOffDownloads = true;
    await openCourse(tester);
    await tester.tap(find.byTooltip('Download Chant'));
    await waitFor(tester, "The download didn't finish");

    final player = await openVideo(tester, 'Chant');
    expect(player.calls.single, contains('https://staging.sherab.org/media/'));
  });

  testWidgets('a video is downloaded once, however often it is tapped', (
    tester,
  ) async {
    await openCourse(tester);
    await tester.tap(find.byTooltip('Download Chant'));
    await tester.pump();
    await tester.tap(find.byTooltip('Download Chant'), warnIfMissed: false);
    await waitFor(tester, 'On this phone');
    await letServerAnswer(tester);

    expect(openEdx.mediaRequests, hasLength(1));
  });

  testWidgets('only a single file can be downloaded', (tester) async {
    await openCourse(tester);

    expect(find.byTooltip('Download Interview'), findsNothing);
    expect(find.byTooltip('Download Website video'), findsNothing);
  });

  testWidgets('a YouTube video gets a YouTube player', (tester) async {
    openEdx.talkIsAlsoOnYouTube = true;
    await openCourse(tester);
    final first = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    expect(first.source.isYouTube, isFalse);
    first.reach(9);
    await tester.pump();
    await choose(tester, 'Speed', '1.5x');
    await choose(tester, 'Source', 'YouTube');

    expect(first.calls.last, 'dispose');
    final second = players.last;
    expect(second.source.isYouTube, isTrue);
    expect(second.calls, [
      'speed 1.5',
      'quality null',
      'open https://www.youtube.com/watch?v=aqz-KE-bpKQ at 9',
    ]);
    // The screen now follows the new player, and only that one.
    second.reach(13);
    await tester.pump();
    expect(spoken('Rest.'), findsOneWidget);
    second.reach(17);
    await waitFor(tester, 'Watched. The server agrees.');
  });

  testWidgets('says why a video does not play, and can try again', (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Chant');
    player
      ..reach(6)
      ..fail('No internet');
    await tester.pump();
    expect(find.text("The video doesn't play: No internet"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    expect(player.calls.last, endsWith('talk.mp4 at 6'));
  });

  testWidgets('the learner pauses, goes on, and moves through the video', (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    player.reach(5);
    await tester.pump();
    expect(find.text('0:05 / 0:20'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    expect(player.calls.last, 'pause');
    player.playback.value = const Playback(
      position: Duration(seconds: 5),
      duration: FakePlayer.length,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Play'));
    expect(player.calls.last, 'play');

    // The middle of the slider is the middle of the video.
    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(player.calls.last, 'seek 10');
  });

  testWidgets('a video keeps its place while it is still opening', (
    tester,
  ) async {
    await openCourse(tester);
    (await openVideo(tester, 'Chant')).reach(9);
    await leave(tester);
    final again = await openVideo(tester, 'Chant');
    await tester.tap(find.byType(Slider));
    await tester.pump();
    await leave(tester);
    expect(again.calls, hasLength(2), reason: 'only opened and disposed');

    final later = await openVideo(tester, 'Chant');
    expect(later.calls.single, endsWith(' at 9'));
  });

  testWidgets("YouTube's player keeps its own controls", (tester) async {
    await openCourse(tester);
    (await openVideo(tester, 'Interview')).reach(5);
    await tester.pump();

    expect(find.byType(Slider), findsNothing);
    expect(find.byTooltip('Pause'), findsNothing);
  });

  testWidgets('everything fits when the phone is held sideways', (
    tester,
  ) async {
    openEdx.hasTranscripts = false;
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    // A small phone.
    tester.view.physicalSize = const Size(640, 340);
    await waitFor(tester, "The transcript didn't load (404)");
    player.fail('No internet');
    await tester.pumpAndSettle();

    expect(find.text('Try again').hitTestable(), findsOneWidget);
    expect(
      find.text("The transcript didn't load (404)").hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('full screen shows only the video, and back leaves it', (
    tester,
  ) async {
    final orientations = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientations.add(call.arguments);
        }
        return null;
      },
    );
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    player.reach(5);
    await tester.pump();
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome & sit down.'), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(orientations.single, [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ]);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await waitFor(tester, 'Welcome & sit down.');
    expect(orientations.last, isEmpty);
    // The same video played on all the time.
    expect(player.calls, hasLength(1));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(player.calls.last, 'dispose');
  });

  testWidgets('full screen says why a video does not play', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Chant');
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pumpAndSettle();
    player.fail('No internet');
    await tester.pump();
    await tester.tap(find.text('Try again'));

    expect(player.calls.last, startsWith('open '));
  });

  testWidgets('leaving the lesson from full screen turns the phone back', (
    tester,
  ) async {
    Object? orientations;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientations = call.arguments;
        }
        return null;
      },
    );
    await openCourse(tester);
    await openVideo(tester, 'Chant');
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pumpAndSettle();
    expect(orientations, isNotEmpty);

    // Such as when the app signs the learner out.
    await tester.pumpWidget(const SizedBox());
    expect(orientations, isEmpty);
  });

  testWidgets('the learner opens the small window, if the phone has one', (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Chant');
    await tester.tap(find.byTooltip('Small window'));
    await tester.pump();
    expect(player.calls.last, 'small window');
    expect(find.textContaining('no small window'), findsNothing);

    player.hasSmallWindow = false;
    await tester.tap(find.byTooltip('Small window'));
    await tester.pump();
    expect(
      find.text('This phone has no small window, or it is turned off'),
      findsOneWidget,
    );
  });

  testWidgets("Android's small window shows only the video", (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    // Android shrinks the whole app, with all that lies over the video.
    await tester.tap(find.text('Not watched yet'));
    await tester.pumpAndSettle();
    player.showInSmallWindow(true);
    tester.view.physicalSize = const Size(240, 135);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(FakePlayer.picture)),
      const Rect.fromLTWH(0, 0, 240, 135),
    );
    expect(find.byType(BottomSheet), findsNothing);

    tester.view.physicalSize = const Size(400, 800);
    player.showInSmallWindow(false);
    await waitFor(tester, 'Welcome & sit down.');
    expect(player.calls, hasLength(1));
  });

  testWidgets("the lesson stays while an iPhone's small window is open", (
    tester,
  ) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Talk');
    await waitFor(tester, 'Welcome & sit down.');
    player.showInSmallWindow(true);
    await tester.pumpAndSettle();

    expect(find.text('Welcome & sit down.'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('the results say when the small window opened', (tester) async {
    await openCourse(tester);
    final player = await openVideo(tester, 'Chant');
    player
      ..reach(9)
      ..showInSmallWindow(true)
      ..showInSmallWindow(false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not watched yet'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Small window opened at 0:09'), findsOneWidget);
    expect(find.textContaining('Small window closed at 0:09'), findsOneWidget);
  });

  testWidgets('the results can be copied, without who the learner is', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await openCourse(tester);
    final player = await openVideo(tester, 'Chant');
    await choose(tester, 'Speed', '2.0x');
    player.reach(17);
    await waitFor(tester, 'Watched. The server agrees.');
    await leave(tester);
    await tester.tap(find.byTooltip('Copy the results'));
    await tester.pump();

    expect(copied, contains('Chant: Watched. The server agrees.'));
    expect(copied, contains('Opened MP4 fallback at 0:00'));
    expect(copied, contains('Speed 2.0x'));
    expect(copied, contains('80% reached at 0:17'));
    for (final secret in ['tashi', 'correct horse', 'refresh-1', 'https']) {
      expect(copied, isNot(contains(secret)));
    }
  });

  test('is never part of the version learners get', () {
    expect(
      () => startVideoTrial(
        AppSettings.forVersion('production'),
        newPlayer: FakePlayer.new,
        folder: phone,
      ),
      throwsArgumentError,
    );
  });
}
