import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/pictures/server_picture.dart';
import 'package:wb_academy/lesson/video_screen.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_player.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// The page that leads from one video of a course to the next.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;
  FakeVideo video() => FakeWebView.current.video!;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Talks', [
            FakeBlock.unit('Listening', [
              FakeBlock.video('Refuge', youTube: 'refuge-0001'),
              FakeBlock.text(),
              FakeBlock.video('Bodhicitta', youTube: 'bodhi-00002'),
            ]),
          ]),
          FakeBlock.subsection('Later', isLocked: true, [
            FakeBlock.unit('More', [FakeBlock.video('Not yet')]),
          ]),
        ]),
        FakeBlock.section('Week 2', [
          FakeBlock.subsection('More talks', [
            FakeBlock.unit('Patience', [
              FakeBlock.video('Patience', youTube: 'patience-03'),
            ]),
          ]),
        ]),
      ]
      ..last = null;
    (await FakeLms.start()).answer = accounts.answer;
  });

  /// [finder] on the page with the video.
  Finder onPage(Finder finder) =>
      find.descendant(of: find.byType(VideoScreen), matching: finder);

  /// Goes to the page with the video after [button] is pressed.
  Future<void> goToVideo(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await letRequestsFinish(tester);
    FakeWebView.current.video?.arrive();
    await tester.pumpAndSettle();
  }

  Future<void> openVideo(WidgetTester tester, String name) async {
    await openContent(tester, 'Videos');
    await goToVideo(tester, listed(name));
  }

  /// The small picture of [name], among those above the video.
  Finder small(String name) => onPage(find.bySemanticsLabel(RegExp('^$name,')));

  /// How much of a video the line on its picture shows.
  double? line(WidgetTester tester, Finder place) {
    final line = find.descendant(
      of: place,
      matching: find.byType(LinearProgressIndicator),
    );
    if (line.evaluate().isEmpty) return null;
    return tester.widget<LinearProgressIndicator>(line).value;
  }

  testWidgets('leads to the video before and the next', (tester) async {
    await openVideo(tester, 'Refuge');
    expect(onPage(find.text('Refuge')), findsWidgets);
    expect(onPage(find.text('Week 1 / Talks')), findsOneWidget);
    expect(video().id, 'refuge-0001');
    // There is none before.
    expect(onPage(find.text('Prev')), findsNothing);

    await goToVideo(tester, find.text('Next'));
    expect(video().id, 'bodhi-00002');
    // Not the text between them, nor what is still locked.
    await goToVideo(tester, find.text('Next'));
    expect(video().id, 'patience-03');
    expect(onPage(find.text('Week 2 / More talks')), findsOneWidget);
    expect(onPage(find.text('Next')), findsNothing);
    expect(onPage(find.text('Finish')), findsNothing);

    await goToVideo(tester, find.text('Prev'));
    expect(video().id, 'bodhi-00002');
  }, variant: bothPhones);

  testWidgets('opens from the next video on course Home too', (tester) async {
    await openCourse(tester);
    await nextCard(tester);
    await goToVideo(tester, row('Refuge'));
    expect(video().id, 'refuge-0001');
    expect(find.byType(VideoScreen), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('leads to each video by its picture', (tester) async {
    await openVideo(tester, 'Refuge');
    expect(small('Not yet'), findsNothing);
    await goToVideo(tester, small('Patience'));
    expect(video().id, 'patience-03');
    expect(
      tester.getSemantics(small('Patience')),
      isSemantics(isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(small('Refuge')),
      isSemantics(isSelected: false),
    );
  }, variant: bothPhones);

  testWidgets('shows the picture of the video that plays, among many', (
    tester,
  ) async {
    contents.sections = [
      FakeBlock.section('Week 1', [
        FakeBlock.subsection('Talks', [
          FakeBlock.unit('Listening', [
            for (var i = 1; i <= 60; i++) FakeBlock.video('Talk $i'),
          ]),
        ]),
      ]),
    ];
    await openContent(tester, 'Videos');
    await goToVideo(tester, find.text('Talk 40'));
    expect(small('Talk 40').hitTestable(), findsOneWidget);
    expect(small('Talk 1'), findsNothing);
    await goToVideo(tester, find.text('Next'));
    await goToVideo(tester, find.text('Next'));
    await goToVideo(tester, find.text('Next'));
    expect(small('Talk 43').hitTestable(), findsOneWidget);
  });

  testWidgets('has nowhere to go if there is only one', (tester) async {
    contents.sections = [
      FakeBlock.section('Week 1', [
        FakeBlock.subsection('Talks', [
          FakeBlock.unit('Listening', [FakeBlock.video('Refuge')]),
        ]),
      ]),
    ];
    await openVideo(tester, 'Refuge');
    expect(onPage(find.byType(MainButton)), findsNothing);
    expect(onPage(find.byType(OtherButton)), findsNothing);
    expect(small('Refuge'), findsNothing);
  });

  testWidgets('leaves the height to the video while the phone is sideways', (
    tester,
  ) async {
    await openVideo(tester, 'Refuge');
    tester.view.physicalSize = const Size(844, 390) * 3;
    await tester.pumpAndSettle();
    expect(small('Patience'), findsNothing);
    expect(onPage(find.text('Next')).hitTestable(), findsOneWidget);
    expect(tester.getSize(find.byType(WebViewWidget)).height, greaterThan(200));
  }, variant: bothPhones);

  testWidgets('leaves one in an exam with a time limit to the browser', (
    tester,
  ) async {
    final browser = FakeBrowser.install();
    final exam = FakeBlock.subsection('Exam', kind: 'Exam', isTimed: true, [
      FakeBlock.unit('Questions', [
        FakeBlock.video('Case study', youTube: 'case-study1'),
      ]),
    ]);
    contents.sections.last.parts.insert(0, exam);
    await openContent(tester, 'Videos');
    await goToVideo(tester, listed('Case study'));
    expect(FakeWebView.current.video, isNull);
    await press(tester, 'Open in browser');
    expect(browser.opened.single, endsWith('/jump_to/${contents.idOf(exam)}'));
    await tapAndWait(tester, find.byType(GoBack));

    // The other videos don't lead there either.
    await goToVideo(tester, listed('Bodhicitta'));
    expect(small('Patience'), findsOneWidget);
    expect(small('Case study'), findsNothing);
    await goToVideo(tester, find.text('Next'));
    expect(video().id, 'patience-03');
  }, variant: bothPhones);

  /// Puts a video of our own in the place of the last one.
  void addOurOwn() => contents.sections.last.parts.first.parts.first.parts
    ..clear()
    ..add(
      FakeBlock.video(
        'Patience',
        youTube: null,
        file: 'https://example.org/patience.mp4',
      ),
    );

  testWidgets('plays one of our own too', (tester) async {
    addOurOwn();
    await openContent(tester, 'Videos');
    await tester.ensureVisible(find.text('Patience'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patience'));
    await letRequestsFinish(tester);
    final file = FakePlayer.current.file!..arrive();
    await tester.pumpAndSettle();
    expect(file.plays, isTrue);
    await goToVideo(tester, find.text('Prev'));
    expect(FakePlayer.current.file, isNull);
    expect(video().id, 'bodhi-00002');
  }, variant: bothPhones);

  group('the picture of a video', () {
    testWidgets('comes from YouTube', (tester) async {
      await openContent(tester, 'Videos');
      final pictures = [
        for (final image in tester.widgetList<Image>(find.byType(Image)))
          if (image.image case ServerPicture(:final address)) '$address',
      ];
      expect(
        pictures,
        containsAll([
          'https://i.ytimg.com/vi/refuge-0001/mqdefault.jpg',
          'https://i.ytimg.com/vi/patience-03/mqdefault.jpg',
        ]),
      );
      expect(
        accounts.courses.picturesAsked,
        contains('/vi/refuge-0001/mqdefault.jpg'),
      );
    }, variant: bothPhones);

    testWidgets('is only a sign for one of our own', (tester) async {
      addOurOwn();
      await openContent(tester, 'Videos');
      Finder inPicture(Finder what) =>
          find.descendant(of: listed('Patience'), matching: what);
      expect(inPicture(find.byType(Image)), findsNothing);
      expect(inPicture(findAppIcon(AppIcon.video)), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('says how far the learner watched', (tester) async {
      await openVideo(tester, 'Refuge');
      expect(line(tester, small('Refuge')), isNull);
      video().play(42);
      await goToVideo(tester, find.text('Next'));
      expect(line(tester, small('Refuge')), 0.42);
      expect(
        onPage(find.bySemanticsLabel('Refuge, 42% watched')),
        findsOneWidget,
      );

      await tapAndWait(tester, find.byType(GoBack));
      expect(line(tester, listed('Refuge')), 0.42);
      expect(line(tester, listed('Patience')), isNull);
      expect(
        tester.getSemantics(listed('Refuge')).label,
        contains('42 percent completed'),
      );

      // On course Home too.
      await choose(tester, 'Home');
      await nextCard(tester);
      expect(line(tester, row('Refuge')), 0.42);
      expect(
        find.bySemanticsLabel(
          RegExp('Refuge.*42 percent completed', dotAll: true),
        ),
        findsOneWidget,
      );
    }, variant: bothPhones);

    testWidgets('is marked once the video is watched', (tester) async {
      await openVideo(tester, 'Refuge');
      video().play(90);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(onPage(find.bySemanticsLabel('Completed')), findsOneWidget);
      expect(
        onPage(find.bySemanticsLabel('Refuge, completed')),
        findsOneWidget,
      );
      await tapAndWait(tester, find.byType(GoBack));
      expect(doneMark('Refuge'), findsOneWidget);
      expect(line(tester, listed('Refuge')), 1);
    });
  });
}
