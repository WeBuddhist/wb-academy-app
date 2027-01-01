import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/time_slider.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_player.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// A video of our own, as a lesson. It plays in the phone's own player, with
/// buttons of ours.
void main() {
  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock talk;
  FakeFile file() => FakePlayer.current.file!;

  Finder button(String label) => iconAction(label).hitTestable();

  /// Touches the video where it has no buttons.
  Future<void> touch(WidgetTester tester) async {
    final corner = tester.getTopLeft(find.byKey(FakeFile.picture));
    await tester.tapAt(corner + const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pressOnVideo(WidgetTester tester, String label) async {
    if (button(label).evaluate().isEmpty) await touch(tester);
    await tester.tap(button(label));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Presses [what], which leads to a video. A sign turns there until it is ready.
  Future<void> goToVideo(WidgetTester tester, String what) async {
    await tester.tap(find.text(what));
    await letRequestsFinish(tester);
    file().arrive();
    await tester.pumpAndSettle();
  }

  int secondsIn() => file().position.inSeconds;

  /// A transcript with one line.
  const middle = {'en': '1\n00:00:50,000 --> 00:01:30,000\nThe middle.\n'};

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    talk = FakeBlock.video(
      'The talk',
      youTube: null,
      file: 'https://example.org/talk.mp4',
    );
    beginWith(contents, talk);
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
  });

  testWidgets('plays in the app, from its beginning', (tester) async {
    await openTalk(tester);
    expect(onLesson('Listening').hitTestable(), findsOneWidget);
    expect('${file().address}', 'https://example.org/talk.mp4');
    expect(find.byKey(FakeFile.picture), findsOneWidget);
    expect((file().plays, file().began), (true, Duration.zero));
  }, variant: bothPhones);

  group('has buttons of our own', () {
    testWidgets('to pause and go on', (tester) async {
      await openTalk(tester);
      await pressOnVideo(tester, 'Pause');
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      expect(file().plays, isTrue);
    }, variant: bothPhones);

    testWidgets('to begin again after its end', (tester) async {
      await openTalk(tester);
      await file().playTo(tester, const Duration(seconds: 101));
      await tester.pumpAndSettle();
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      await tester.pump(const Duration(seconds: 2));
      expect((file().plays, file().began), (true, Duration.zero));
      expect(button('Pause'), findsOneWidget);
      await letRequestsFinish(tester);
    }, variant: bothPhones);

    testWidgets('to go back and on', (tester) async {
      await openTalk(tester);
      await pressOnVideo(tester, 'Pause');
      final before = file().position;
      await pressOnVideo(tester, 'Forward 10 seconds');
      await pressOnVideo(tester, 'Forward 10 seconds');
      expect(file().position, before + const Duration(seconds: 20));
      await pressOnVideo(tester, 'Back 10 seconds');
      expect(file().position, before + const Duration(seconds: 10));
      // It doesn't play because of that.
      expect(file().plays, isFalse);

      await pressOnVideo(tester, 'Back 10 seconds');
      await pressOnVideo(tester, 'Back 10 seconds');
      expect(file().position, Duration.zero);
      for (var i = 0; i < 11; i++) {
        await pressOnVideo(tester, 'Forward 10 seconds');
      }
      expect(secondsIn(), 100);
      await letRequestsFinish(tester);
    }, variant: bothPhones);

    testWidgets('to go anywhere', (tester) async {
      await openTalk(tester);
      await pressOnVideo(tester, 'Pause');
      final before = secondsIn();
      final slider = tester.getRect(find.byType(TimeSlider));
      final finger = await tester.startGesture(
        slider.centerLeft +
            Offset(slider.width * file().position.inMilliseconds / 100000, 0) +
            const Offset(16, 0),
      );
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(Offset(slider.width / 20, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The learner sees where they would go.
      final there = tester.widget<Text>(find.textContaining(' / 1:40')).data!;
      expect(int.parse(there.substring(2, 4)), inInclusiveRange(40, 65));
      expect(secondsIn(), before);

      await finger.up();
      await tester.pump();
      expect(find.text(there), findsOneWidget);
      expect(there, '0:${secondsIn()} / 1:40');
    }, variant: bothPhones);

    testWidgets('that go while it plays', (tester) async {
      await openTalk(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(button('Pause'), findsNothing);
      await touch(tester);
      expect(button('Pause'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(button('Pause'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(button('Pause'), findsNothing);

      // Or at once, to see what is behind them.
      await touch(tester);
      await touch(tester);
      expect(button('Pause'), findsNothing);
    });

    testWidgets('that stay while the learner holds the time', (tester) async {
      await openTalk(tester);
      if (button('Pause').evaluate().isEmpty) await touch(tester);
      final slider = tester.getRect(find.byType(TimeSlider));
      final finger = await tester.startGesture(slider.center);
      await finger.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(seconds: 4));
      expect(button('Pause'), findsOneWidget);
      await finger.up();
      await tester.pump(const Duration(seconds: 2));
      expect(button('Pause'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(button('Pause'), findsNothing);
    }, variant: bothPhones);

    testWidgets('that stay while it is paused', (tester) async {
      await openTalk(tester);
      await pressOnVideo(tester, 'Pause');
      await tester.pump(const Duration(seconds: 10));
      expect(button('Play'), findsOneWidget);
      // Unless the learner wants to see what is behind them.
      await touch(tester);
      expect(button('Play'), findsNothing);
      await touch(tester);
      expect(button('Play'), findsOneWidget);
    });

    testWidgets('that stay for a screen reader', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final reader = tester.ensureSemantics();
      await openTalk(tester, settles: false);
      await tester.pump(const Duration(seconds: 10));
      expect(button('Pause'), findsOneWidget);
      final slider = find.semantics.byLabel('Position in the video');
      expect(slider.evaluate().single.value, '0:${secondsIn()} / 1:40');
      final before = secondsIn();
      tester.semantics.increase(slider);
      await tester.pump();
      expect(secondsIn(), before + 10);
      reader.dispose();
    }, variant: bothPhones);

    testWidgets('that come for a keyboard', (tester) async {
      await openTalk(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(button('Pause'), findsNothing);
      for (var i = 0; i < 20 && button('Pause').evaluate().isEmpty; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pump(const Duration(seconds: 5));
      expect(button('Pause'), findsOneWidget);
      file().stall();
      await tester.pump(const Duration(seconds: 5));
      expect(button('Pause'), findsOneWidget);
    }, variant: bothPhones);
  });

  group('plays as fast as the learner chose', () {
    Future<void> chooseSpeed(WidgetTester tester, String speed) async {
      await pressOnVideo(tester, 'Playback speed');
      await tester.pumpAndSettle();
      await tester.tap(find.text(speed));
      await tester.pumpAndSettle();
    }

    testWidgets('and remembers it', (tester) async {
      contents.sections.first.parts.first.parts.add(
        FakeBlock.unit('More', [
          FakeBlock.video(
            'More',
            youTube: null,
            file: 'https://example.org/more.mp4',
          ),
        ]),
      );
      await openTalk(tester);
      expect(file().speed, 1);
      await chooseSpeed(tester, '1.5×');
      expect(file().speed, 1.5);
      expect(file().plays, isTrue);

      await press(tester, 'Next');
      await goToVideo(tester, 'Next');
      expect('${file().address}', contains('more'));
      expect(file().speed, 1.5);
    }, variant: bothPhones);

    testWidgets('also after the app was closed', (tester) async {
      await openTalk(tester);
      await chooseSpeed(tester, '0.5×');
      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressCard(tester);
      await letRequestsFinish(tester);
      await goToVideo(tester, 'Start Course');
      expect(file().speed, 0.5);
    });
  });

  group('in full screen', () {
    /// What the app asked of the phone's screen.
    late List<Object?> turns;

    /// The video is of that [size], and the [screen] is upright unless given.
    Future<void> fillScreen(
      WidgetTester tester, {
      Size? size,
      Size? screen,
    }) async {
      turns = keepTurns(tester);
      await openTalk(tester, size: size);
      if (screen != null) {
        tester.view.physicalSize = screen * 3;
        await tester.pump();
      }
      await pressOnVideo(tester, 'Full screen');
      await tester.pumpAndSettle();
      expect(onLesson('Listening'), findsNothing);
      expect(find.byKey(FakeFile.picture), findsOneWidget);
      expect(file().plays, isTrue);
      expect(FakePlayer.current.open, 1);
    }

    void expectLessonAgain() {
      expect(onLesson('Listening'), findsOneWidget);
      expect(file().plays, isTrue);
      // As the learner holds the phone.
      expect(turns.last, isEmpty);
    }

    testWidgets('turns the screen, and has the same buttons', (tester) async {
      await fillScreen(tester);
      expect(turns, [
        // Otherwise an iPhone would stay sideways afterwards.
        ['DeviceOrientation.portraitUp'],
        ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
      ]);
      await pressOnVideo(tester, 'Pause');
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      await pressOnVideo(tester, 'Exit full screen');
      await tester.pumpAndSettle();
      expectLessonAgain();
    }, variant: bothPhones);

    testWidgets('leads back to a screen that was sideways before', (
      tester,
    ) async {
      await fillScreen(tester, screen: const Size(844, 390));
      expect(turns, [
        ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
      ]);
    }, variant: bothPhones);

    testWidgets('leads back with Android’s own way back', (tester) async {
      await fillScreen(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectLessonAgain();
    });

    testWidgets('stays upright for a video that is', (tester) async {
      await fillScreen(tester, size: const Size(1080, 1920));
      expect(turns, isEmpty);
    }, variant: bothPhones);

    testWidgets('ends if the video can’t go on', (tester) async {
      await fillScreen(tester);
      file().fail();
      // Also while the app finds out why.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(onLesson('Listening').hitTestable(), findsOneWidget);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(
        onLesson('This video doesn’t play in the app.').hitTestable(),
        findsOneWidget,
      );
    });
  });

  group('shows that it waits', () {
    Finder sign() => find.bySemanticsLabel(RegExp('Please wait'));

    testWidgets('until the player is there', (tester) async {
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(sign(), findsOneWidget);
      file().arrive();
      await tester.pumpAndSettle();
      expect(sign(), findsNothing);
      expect(file().plays, isTrue);
    }, variant: bothPhones);

    // An iPhone's player doesn't say so.
    for (final says in [true, false]) {
      testWidgets('for the internet, ${says ? 'on Android' : 'on iPhone'}', (
        tester,
      ) async {
        await openTalk(tester);
        file().stall(says: says);
        await tester.pump(const Duration(seconds: 1));
        expect(sign(), findsOneWidget);
        file().goOn();
        await tester.pump(const Duration(seconds: 1));
        expect(sign(), findsNothing);
        expect(file().plays, isTrue);
      }, variant: says ? const DefaultTestVariant() : onIPhone);
    }

    testWidgets('but not once the learner paused it', (tester) async {
      await openTalk(tester);
      file().stall();
      await tester.pump(const Duration(seconds: 1));
      await pressOnVideo(tester, 'Pause');
      await tester.pump(const Duration(seconds: 30));
      expect(sign(), findsNothing);
      expect(find.text('Try Again'), findsNothing);
    });
  });

  group('that can’t play says so,', () {
    const offline = 'Slow or no internet connection';
    const doesNotPlay = 'This video doesn’t play in the app.';

    testWidgets('as when the internet goes, and can play later', (
      tester,
    ) async {
      await openTalk(tester);
      await file().playTo(tester, const Duration(seconds: 40));
      file().stall();
      await tester.pump(const Duration(seconds: 19));
      expect(find.text(offline), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await letRequestsFinish(tester);
      expect(find.text(offline), findsOneWidget);
      expect(FakePlayer.current.file, isNull);

      await goToVideo(tester, 'Try Again');
      expect(find.text(offline), findsNothing);
      expect(file().began?.inSeconds, 40);
    }, variant: bothPhones);

    testWidgets('as when too little of it comes', (tester) async {
      await openTalk(tester);
      file().stall();
      for (var i = 0; i < 21; i++) {
        await tester.pump(const Duration(seconds: 1));
        FakePlayer.current.file?.trickle();
      }
      await tester.pumpAndSettle();
      await letRequestsFinish(tester);
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('as when it never comes', (tester) async {
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('also once the learner touches the transcript', (tester) async {
      talk.transcripts = middle;
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      file().fail();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('The middle.'));
      await tester.pumpAndSettle();
      expect(find.text(doesNotPlay), findsOneWidget);
      await goToVideo(tester, 'Try Again');
      expect((file().plays, file().began?.inSeconds), (true, 50));
    }, variant: bothPhones);

    for (final (why, address, isOnline, message) in [
      ('the file is missing', null, true, doesNotPlay),
      // Neither phone plays it, however good the internet is.
      ('it isn’t encrypted', 'http://example.org/a.mp4', true, doesNotPlay),
      ('there is no internet', null, false, offline),
    ]) {
      testWidgets('as when $why', (tester) async {
        if (address != null) talk.file = address;
        final browser = FakeBrowser.install();
        await openCourse(tester);
        await tester.tap(find.text('Start Course'));
        await letRequestsFinish(tester);
        lms.online = isOnline;
        file().fail();
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        await press(tester, 'Open in browser');
        expect(
          browser.opened.single,
          contains('/jump_to/${contents.idOf(talk)}'),
        );
      }, variant: bothPhones);
    }
  });

  group('stops', () {
    testWidgets('when the learner leaves the lesson', (tester) async {
      await openTalk(tester);
      await press(tester, 'Next');
      expect(FakePlayer.current.file, isNull);
      expect(FakePlayer.current.isHeld, isFalse);
    });

    testWidgets('when the learner leaves the app, and stays so', (
      tester,
    ) async {
      await openTalk(tester);
      leaveAndComeBack(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      expect(file().plays, isTrue);
      await letRequestsFinish(tester);
    }, variant: bothPhones);

    testWidgets('and doesn’t begin if they left before it could', (
      tester,
    ) async {
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      leave(tester);
      file().arrive();
      await tester.pump(const Duration(seconds: 1));
      // Not for an instant, because that would stop the learner's music.
      expect(file().began, isNull);
      comeBack(tester);
      await tester.pumpAndSettle();
      expect(button('Play'), findsOneWidget);
      await letRequestsFinish(tester);
    });

    testWidgets('for a call, and doesn’t go on after it', (tester) async {
      await openTalk(tester);
      file().interrupt();
      await tester.pump(const Duration(seconds: 1));
      expect(button('Play'), findsOneWidget);
      // Android's own would.
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      expect(file().plays, isTrue);
    }, variant: bothPhones);

    testWidgets('but not when the player only stumbles', (tester) async {
      await openTalk(tester);
      file().stumble();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(file().plays, isTrue);
    }, variant: bothPhones);

    testWidgets('when the headphones come out of an Android phone', (
      tester,
    ) async {
      await openTalk(tester);
      await FakePlayer.current.unplug();
      await tester.pump(const Duration(seconds: 1));
      expect(file().plays, isFalse);
      expect(button('Play'), findsOneWidget);
    });
  });

  testWidgets('keeps an Android phone’s screen on while it plays', (
    tester,
  ) async {
    await openTalk(tester);
    expect(FakePlayer.current.isHeld, isTrue);
    await pressOnVideo(tester, 'Pause');
    expect(FakePlayer.current.isHeld, isFalse);
  });

  group('knows how far the learner is:', () {
    testWidgets('it goes on from there', (tester) async {
      await openTalk(tester);
      await file().playTo(tester, const Duration(seconds: 40));
      await press(tester, 'Next');
      await goToVideo(tester, 'Prev');
      expect(file().began?.inSeconds, 40);
    }, variant: bothPhones);

    testWidgets('it is completed past 80%, and can begin again', (
      tester,
    ) async {
      await openTalk(tester);
      await file().playTo(tester, const Duration(seconds: 79));
      await letRequestsFinish(tester);
      expect(contents.reported, isEmpty);
      await file().playTo(tester, const Duration(seconds: 81));
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(contents.reported, [contents.idOf(talk)]);
      expect(completedMark, findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      expect(file().plays, isFalse);
      await pressOnVideo(tester, 'Play');
      expect((file().plays, file().began), (true, Duration.zero));
      expect(contents.reported, hasLength(1));
    }, variant: bothPhones);
  });

  testWidgets('begins at the line that the learner touched meanwhile', (
    tester,
  ) async {
    talk.transcripts = middle;
    await openCourse(tester);
    await tester.tap(find.text('Start Course'));
    await letRequestsFinish(tester);
    await tester.tap(find.text('The middle.'));
    await tester.pump();
    file().arrive();
    await tester.pumpAndSettle();
    expect((file().plays, file().began?.inSeconds), (true, 50));
  });

  group('takes a while to go to a line,', () {
    setUp(() {
      talk.transcripts = middle;
      FakePlayer.current.toMove = const Duration(seconds: 2);
    });

    testWidgets('also to the one that the learner touched as it began', (
      tester,
    ) async {
      await openCourse(tester);
      await tester.tap(find.text('Start Course'));
      await letRequestsFinish(tester);
      file().arrive();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('The middle.'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect((file().plays, file().began?.inSeconds), (true, 50));
    }, variant: bothPhones);

    testWidgets('and then plays', (tester) async {
      await openTalk(tester);
      await pressOnVideo(tester, 'Pause');
      await tester.tap(find.text('The middle.'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect((file().plays, file().began?.inSeconds), (true, 50));
      await letRequestsFinish(tester);
    }, variant: bothPhones);

    testWidgets('but not if the learner paused it meanwhile', (tester) async {
      await openTalk(tester);
      await tester.tap(find.text('The middle.'));
      await tester.pump(const Duration(milliseconds: 300));
      await pressOnVideo(tester, 'Pause');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(file().plays, isFalse);
      expect(button('Play'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('and waits there when it has ended', (tester) async {
      await openTalk(tester);
      await file().playTo(tester, const Duration(seconds: 101));
      await pressOnVideo(tester, 'Back 10 seconds');
      await pressOnVideo(tester, 'Play');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect((file().plays, file().began?.inSeconds), (true, 90));
      await letRequestsFinish(tester);
    }, variant: bothPhones);
  });

  testWidgets('follows its transcript, also from its end', (tester) async {
    talk.transcripts = {
      'en':
          '1\n00:00:01,000 --> 00:00:09,000\nWelcome.\n\n'
          '2\n00:00:50,000 --> 00:01:30,000\nThe middle.\n',
    };
    await openTalk(tester);
    await tester.tap(find.text('The middle.'));
    await tester.pump(const Duration(milliseconds: 300));
    expect((file().plays, secondsIn()), (true, 50));
    await tester.pump(const Duration(minutes: 1));
    await letRequestsFinish(tester);
    expect(file().plays, isFalse);
    await tester.tap(find.text('The middle.'));
    await tester.pump(const Duration(milliseconds: 300));
    expect((file().plays, secondsIn()), (true, 50));
  }, variant: bothPhones);
}
