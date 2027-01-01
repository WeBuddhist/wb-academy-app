import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/go_on_button.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// The transcript below a video.
void main() {
  const title = 'Subtitles';

  late FakeLms lms;
  late FakeContents contents;
  FakeVideo video() => FakeWebView.current.video!;

  setUp(() async {
    useNewPhone();
    final accounts = FakeAccounts();
    contents = accounts.contents;
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
  });

  /// Opens the first of two lessons, each a video with such transcripts. The
  /// phone's [language] changes just before. The player is there at once if it
  /// [arrives].
  Future<void> openVideo(
    WidgetTester tester,
    Map<String, String?> transcripts, {
    Map<String, String?> ofNext = const {},
    Locale? language,
    bool arrives = true,
    bool isOnline = true,
  }) async {
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            FakeBlock.unit('Listening', [
              FakeBlock.video('The talk', transcripts: transcripts),
            ]),
            FakeBlock.unit('More', [
              FakeBlock.video('Questions', transcripts: ofNext),
            ]),
          ]),
        ]),
      ]
      ..last = null;
    await openCourse(tester);
    if (language != null) {
      tester.platformDispatcher.localesTestValue = [language];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpAndSettle();
    }
    lms.online = isOnline;
    await tester.tap(find.byType(GoOnButton));
    await letRequestsFinish(tester);
    if (!arrives) {
      // The page slides in, and a sign turns on it.
      return tester.pump(const Duration(seconds: 1));
    }
    video().arrive();
    await tester.pumpAndSettle();
  }

  Future<void> playAt(WidgetTester tester, num seconds) async {
    video().play(seconds, length: 9000);
    await tester.pumpAndSettle();
  }

  /// The line that is marked, if one is.
  String? spoken(WidgetTester tester) {
    final marked = find.byWidgetPredicate(
      (it) => it is Semantics && it.properties.selected == true,
    );
    if (marked.evaluate().isEmpty) return null;
    return tester
        .widget<Text>(find.descendant(of: marked, matching: find.byType(Text)))
        .data;
  }

  testWidgets('follows the video', (tester) async {
    await openVideo(tester, {'en': english});
    expect(find.text(title), findsOneWidget);
    expectInOrder(tester, ['Welcome.', 'Breathe in.', 'Rest.']);
    expect(spoken(tester), isNull);
    await playAt(tester, 1.5);
    expect(spoken(tester), 'Welcome.');
    await playAt(tester, 6);
    expect(spoken(tester), 'Breathe in.');
    await playAt(tester, 400);
    expect(spoken(tester), 'Rest.');
  }, variant: bothPhones);

  testWidgets('leads to the place in the video where a line is spoken', (
    tester,
  ) async {
    await openVideo(tester, {'en': english});
    await tester.tap(find.text('Rest.'));
    expect(video().did, ['seek(12.25)']);
  }, variant: bothPhones);

  testWidgets('leads there as soon as the player is there', (tester) async {
    await openVideo(tester, {'en': english}, arrives: false);
    await tester.tap(find.text('Breathe in.'));
    await tester.tap(find.text('Rest.'));
    // The player can't go anywhere yet.
    expect(video().did, isEmpty);
    video().arrive();
    await tester.pumpAndSettle();
    expect(video().did, ['seek(12.25)']);

    // Only once. This is another player, such as after "Try Again".
    video().fail('other');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try Again'));
    await letRequestsFinish(tester);
    video().arrive();
    await tester.pumpAndSettle();
    expect(video().did, isEmpty);
  }, variant: bothPhones);

  testWidgets('comes too when the learner tries again', (tester) async {
    await openVideo(tester, {'en': english}, arrives: false, isOnline: false);
    video().fail('offline');
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    lms.online = true;
    await tester.tap(find.text('Try Again'));
    await letRequestsFinish(tester);
    video().arrive();
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    await playAt(tester, 6);
    expect(spoken(tester), 'Breathe in.');
  }, variant: bothPhones);

  testWidgets('can have what real files have in them', (tester) async {
    // Staging's begin at 0. Others have a mark at the start, Windows line ends,
    // lines without words, several lines, and a little HTML.
    await openVideo(tester, {
      'en':
          '\uFEFF0\n00:00:00,000 --> 00:00:05,000\nWelcome &amp; sit down.\n\n'
                  '1\n00:00:05,000 --> 00:00:06,000\n\n\n'
                  '2\n00:00:06,000 --> 00:00:12,000\n<i>Breathe in,</i>\n'
                  'breathe out 10\n20\n\n'
                  '3\n1:00:12.5 --> 1:00:20.0\nབཀྲ་ཤིས་བདེ་ལེགས།\n'
              .replaceAll('\n', '\r\n'),
    });
    expectInOrder(tester, [
      'Welcome & sit down.',
      'Breathe in, breathe out 10 20',
      'བཀྲ་ཤིས་བདེ་ལེགས།',
    ]);
    await tester.tap(find.text('བཀྲ་ཤིས་བདེ་ལེགས།'));
    expect(video().did, ['seek(3612.5)']);
  });

  testWidgets('is beside the video while the phone is sideways', (
    tester,
  ) async {
    await openVideo(tester, {'en': english});
    final player = find.byType(WebViewWidget);
    final before = video();
    Future<void> turn(Size size) async {
      tester.view.physicalSize = size * 3;
      await tester.pumpAndSettle();
    }

    expect(
      tester.getTopLeft(find.text('Welcome.')).dy,
      greaterThan(tester.getBottomLeft(player).dy),
    );
    // As wide as the screen, in the shape of most videos.
    expect(tester.getSize(player), const Size(390, 390 * 9 / 16));

    await turn(const Size(844, 390));
    expect(
      tester.getTopLeft(find.text('Welcome.')).dx,
      greaterThan(tester.getTopRight(player).dx),
    );
    expect(find.text('Welcome.').hitTestable(), findsOneWidget);
    expect(tester.getSize(player).height, greaterThan(200));

    await turn(const Size(390, 844));
    // It played on all the time.
    expect(video(), same(before));
  }, variant: bothPhones);

  group('that isn’t there shows nothing about it', () {
    for (final (what, transcripts) in [
      ('if nobody made one', const <String, String?>{}),
      ('if the server only promised it', {'en': null}),
      ('if it has no times', {'en': 'Welcome.\nBreathe in.\n'}),
    ]) {
      testWidgets(what, (tester) async {
        await openVideo(tester, transcripts);
        expect(find.text(title), findsNothing);
        expect(find.textContaining('Welcome'), findsNothing);
      });
    }
  });

  group('in several languages', () {
    for (final (language, transcript) in [
      (const Locale('bo'), 'དབུགས།'),
      // The server has two names for it, and neither is the app's.
      (const Locale('zh', 'HK'), '歡迎。'),
    ]) {
      testWidgets('starts in that of the app, "$language"', (tester) async {
        await openVideo(tester, {
          'en': english,
          'bo': tibetan,
          'zh_HANS': english,
          'zh_HANT': chinese,
        }, language: language);
        expect(find.text(transcript), findsOneWidget);
        expect(find.text('Rest.'), findsNothing);
      });
    }

    testWidgets('starts in the first if it isn’t in that of the app', (
      tester,
    ) async {
      await openVideo(tester, {'bo': tibetan, 'vi': vietnamese});
      expect(find.text('དབུགས།'), findsOneWidget);
    });

    testWidgets('lets the learner choose, and remembers it', (tester) async {
      await openVideo(
        tester,
        {'en': english, 'bo': tibetan},
        ofNext: {'en': english, 'bo': tibetan},
      );
      expect(find.text('Rest.'), findsOneWidget);
      await playAt(tester, 6);
      await press(tester, 'English');
      await press(tester, 'བོད་སྐད་');
      expect(find.text('Rest.'), findsNothing);
      expect(spoken(tester), 'དབུགས།');

      await press(tester, 'Next');
      expect(find.text('དབུགས།'), findsOneWidget);

      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressCard(tester);
      await letRequestsFinish(tester);
      await press(tester, 'Start Course');
      expect(find.text('དབུགས།'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('doesn’t offer one that the server only promised', (
      tester,
    ) async {
      await openVideo(tester, {'en': null, 'bo': tibetan});
      expect(find.text('དབུགས།'), findsOneWidget);
      expect(find.text('English'), findsNothing);
      // There is nothing to choose.
      expect(find.text('བོད་སྐད་'), findsNothing);
    });

    testWidgets('names each in itself, also those the app doesn’t have', (
      tester,
    ) async {
      await openVideo(tester, {
        'en': english,
        'hi': english,
        'zh_HANS': english,
        'tlh': english,
      });
      await press(tester, 'English');
      for (final name in ['हिन्दी', '简体中文', 'tlh']) {
        expect(find.text(name), findsOneWidget);
      }
    });
  });

  group('that is long', () {
    /// A line each five seconds.
    final long = [
      for (var i = 0; i < 1000; i++)
        '$i\n${_time(i * 5)} --> ${_time(i * 5 + 4)}\nLine $i\n',
    ].join('\n');

    testWidgets('moves with the video, also to a place far away', (
      tester,
    ) async {
      await openVideo(tester, {'en': long});
      await playAt(tester, 61);
      expect(find.text('Line 12').hitTestable(), findsOneWidget);
      await playAt(tester, 4001);
      expect(spoken(tester), 'Line 800');
      expect(find.text('Line 800').hitTestable(), findsOneWidget);
      // What was said before stays in sight.
      expect(find.text('Line 799').hitTestable(), findsOneWidget);
      await playAt(tester, 0);
      expect(find.text('Line 0').hitTestable(), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('stays where the learner moves it, for a while', (
      tester,
    ) async {
      await openVideo(tester, {'en': long});
      await playAt(tester, 61);
      await tester.drag(find.text('Line 13'), const Offset(0, -2000));
      await tester.pumpAndSettle();
      final read = find.textContaining('Line').hitTestable().evaluate().first;
      video().play(66, length: 9000);
      await tester.pump(const Duration(seconds: 1));
      expect(read.mounted, isTrue);
      expect(find.text('Line 13').hitTestable(), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      video().play(71, length: 9000);
      await tester.pumpAndSettle();
      expect(find.text('Line 14').hitTestable(), findsOneWidget);
    });

    testWidgets('stays where the learner moves it if the video waits', (
      tester,
    ) async {
      await openVideo(tester, {'en': long});
      await playAt(tester, 61);
      video().pause();
      await tester.drag(find.text('Line 13'), const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Line 12').hitTestable(), findsNothing);
      // It follows again once the video goes on.
      await playAt(tester, 66);
      expect(find.text('Line 13').hitTestable(), findsOneWidget);
    });

    testWidgets('stays in its place for a screen reader', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openVideo(tester, {'en': long});
      await playAt(tester, 4001);
      expect(find.text('Line 0').hitTestable(), findsOneWidget);
    });
  });
}

String _time(int seconds) =>
    '${'${Duration(seconds: seconds)}'.split('.').first.padLeft(8, '0')},000';

const english = '''
1
00:00:01,000 --> 00:00:05,000
Welcome.

2
00:00:06,000 --> 00:00:12,000
Breathe in.

3
00:00:12,250 --> 00:00:20,000
Rest.
''';

const tibetan = '''
1
00:00:01,000 --> 00:00:05,000
བཀྲ་ཤིས་བདེ་ལེགས།

2
00:00:06,000 --> 00:00:20,000
དབུགས།
''';

const vietnamese = '''
1
00:00:01,000 --> 00:00:05,000
Xin chào.
''';

const chinese = '''
1
00:00:01,000 --> 00:00:05,000
歡迎。
''';
