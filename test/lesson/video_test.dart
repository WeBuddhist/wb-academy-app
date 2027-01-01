import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// A video on YouTube, as a lesson. It plays in YouTube's own player, on a small
/// page of ours.
void main() {
  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock talk;
  FakeVideo video() => FakeWebView.current.video!;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    talk = FakeBlock.video('The talk', youTube: 'aB3-_xYz012');
    beginWith(contents, talk);
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
  });

  testWidgets('plays in the app, from its beginning', (tester) async {
    await openTalk(tester);
    expect(onLesson('Listening').hitTestable(), findsOneWidget);
    expect(video().id, 'aB3-_xYz012');
    expect(video().start, 0);
    expect(video().language, 'en');
    // YouTube wants to know which app plays it.
    expect(video().address, 'https://org.webuddhist.academy.staging/');
    expect(openedPages, isEmpty);
  }, variant: bothPhones);

  testWidgets('shows that it loads until its player is there', (tester) async {
    await openCourse(tester);
    await tester.tap(find.text('Start Course'));
    await letRequestsFinish(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);
    // From then on, nothing may lie over it.
    video().arrive();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Please wait'), findsNothing);
  }, variant: bothPhones);

  testWidgets('stops when the learner leaves the lesson', (tester) async {
    await openTalk(tester);
    video().play(5);
    await press(tester, 'Next');
    expect(FakeWebView.current.video, isNull);

    await press(tester, 'Prev');
    video().play(5);
    await tapAndWait(tester, find.byType(GoBack));
    expect(FakeWebView.current.video, isNull);
  });

  testWidgets('stops when the learner leaves the app', (tester) async {
    await openTalk(tester);
    video().play(5);
    leaveAndComeBack(tester);
    await letRequestsFinish(tester);
    expect(video().did, ['pause()']);
  });

  testWidgets('doesn’t start once the learner has left the app', (
    tester,
  ) async {
    await openCourse(tester);
    await tester.tap(find.text('Start Course'));
    await letRequestsFinish(tester);
    leave(tester);
    video().did.clear();
    // YouTube was slow.
    video()
      ..arrive()
      ..play(0);
    expect(video().did, isNotEmpty);
    expect(video().did.toSet(), {'pause()'});

    comeBack(tester);
    video().did.clear();
    video().play(1);
    expect(video().did, isEmpty);
    await letRequestsFinish(tester);
  });

  testWidgets('comes back as it was if an iPhone needed its memory', (
    tester,
  ) async {
    await openTalk(tester);
    Future<void> crash() async {
      video().crash();
      await letRequestsFinish(tester);
      video().arrive();
      await tester.pumpAndSettle();
    }

    video().play(40);
    await crash();
    expect((video().start, video().plays), (40, true));
    video()
      ..play(41)
      ..pause();
    await crash();
    expect((video().start, video().plays), (41, false));
  }, variant: onIPhone);

  testWidgets('leads to the browser with its links', (tester) async {
    final browser = FakeBrowser.install();
    await openTalk(tester);
    video().play(5);
    const link = 'https://www.youtube.com/watch?v=aB3-_xYz012&t=5s';
    expect(await video().press(link), isFalse);
    expect(browser.opened, [link]);
    expect(video().did, ['pause()']);
    // The player's own parts load in it.
    const part = 'https://www.youtube-nocookie.com/embed/aB3-_xYz012';
    expect(await video().press(part, inFrame: true), isTrue);
    expect(browser.opened, [link]);
  });

  group('in full screen on Android', () {
    final fullScreen = find.byKey(FakeVideo.fullScreen).hitTestable();

    /// What the app asked of the phone's screen.
    late List<Object?> turns;

    Future<void> fillScreen(
      WidgetTester tester, {
      bool isUpright = false,
      bool isPaused = false,
    }) async {
      turns = [];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          turns.add(call.arguments);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await openTalk(tester);
      video().play(5);
      if (isPaused) video().pause();
      video().fillScreen(isUpright: isUpright);
      await tester.pumpAndSettle();
      expect(fullScreen, findsOneWidget);
      expect(
        tester.getSize(fullScreen),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
    }

    void expectLessonAgain(WidgetTester tester) {
      expect(fullScreen, findsNothing);
      expect(onLesson('Listening').hitTestable(), findsOneWidget);
      // Android pauses it on the way to full screen.
      expect(video().did, ['goOn()']);
    }

    testWidgets('turns the screen, and the phone’s way back leads out', (
      tester,
    ) async {
      await fillScreen(tester);
      expect(turns, [
        ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
      ]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectLessonAgain(tester);
      // As the learner holds the phone.
      expect(turns.last, isEmpty);
    });

    testWidgets('ends with the button of the player', (tester) async {
      await fillScreen(tester);
      video().leaveFullScreen();
      await tester.pumpAndSettle();
      expectLessonAgain(tester);
    });

    testWidgets('leaves a video paused that was', (tester) async {
      await fillScreen(tester, isPaused: true);
      expect(video().did, isEmpty);
    });

    testWidgets('stays upright for a video that is', (tester) async {
      await fillScreen(tester, isUpright: true);
      expect(turns, isEmpty);
    });
  });

  group('that can’t play says so,', () {
    const tryAgain = 'Try Again';
    const inBrowser = 'Open in browser';
    late FakeBrowser browser;
    setUp(() => browser = FakeBrowser.install());

    Future<void> fail(WidgetTester tester, String why) async {
      video().fail(why);
      await tester.pumpAndSettle();
    }

    testWidgets('as when its owner allows it only on YouTube', (tester) async {
      await openTalk(tester);
      await fail(tester, 'notAllowed');
      expect(find.text('This video doesn’t play in the app.'), findsOneWidget);
      expect(find.text(tryAgain), findsOneWidget);
      // The website couldn't play it either.
      await press(tester, inBrowser);
      expect(browser.opened, ['https://www.youtube.com/watch?v=aB3-_xYz012']);
    }, variant: bothPhones);

    testWidgets('and can play later', (tester) async {
      await openTalk(tester);
      video().play(40);
      await fail(tester, 'offline');
      expect(find.text('Slow or no internet connection'), findsOneWidget);
      await tester.tap(find.text(tryAgain));
      await letRequestsFinish(tester);
      expect(find.text(tryAgain), findsNothing);
      expect(video().start, 40);
      video().play(41);
      await tester.pumpAndSettle();
      expect(find.text('Slow or no internet connection'), findsNothing);
    }, variant: bothPhones);

    testWidgets('and is on the website too', (tester) async {
      await openTalk(tester);
      await fail(tester, 'other');
      expect(find.text('This video doesn’t play in the app.'), findsOneWidget);
      await press(tester, inBrowser);
      expect(
        browser.opened.single,
        contains('/jump_to/${contents.idOf(talk)}'),
      );
    });

    testWidgets('as when the internet goes while it plays', (tester) async {
      await openTalk(tester);
      video()
        ..play(40)
        ..wait();
      await tester.pump(const Duration(seconds: 19));
      await tester.pumpAndSettle();
      expect(find.text('Slow or no internet connection'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Slow or no internet connection'), findsOneWidget);

      // It goes on by itself.
      video().play(41);
      await tester.pumpAndSettle();
      expect(find.text('Slow or no internet connection'), findsNothing);
    });

    testWidgets('as when YouTube never answers', (tester) async {
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(find.text('Slow or no internet connection'), findsOneWidget);
    });
  });

  testWidgets('opens in the browser if it is one of our own', (tester) async {
    for (final video in [
      FakeBlock.video(
        'A file',
        file: 'https://example.org/talk.mp4',
        youTube: null,
      ),
      // Studio can keep the name of another video beside the file.
      FakeBlock.video('A file', file: 'https://example.org/talk.mp4'),
      FakeBlock.video('Only on the website', youTube: null),
    ]) {
      contents.sections.first.parts.first.parts.first.parts
        ..clear()
        ..add(video);
      useNewPhone();
      await openTalk(tester);
      expect(FakeWebView.current.video, isNull);
      expect(
        find.text("This interactive component isn't available on mobile"),
        findsOneWidget,
      );
    }
  });
}
