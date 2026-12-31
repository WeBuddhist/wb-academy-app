import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../voice_over.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// A text lesson: the web page that the server makes of it, inside the app.
void main() {
  const offline = 'Slow or no internet connection';
  const wrong = 'Something went wrong';

  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock verses;
  FakeWebView web() => FakeWebView.current;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    verses = FakeBlock.text();
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            FakeBlock.unit('The verses', [verses]),
            FakeBlock.unit('How to read', [FakeBlock.text()]),
          ]),
        ]),
      ]
      ..last = null;
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
  });

  Future<void> openVerses(WidgetTester tester) async {
    await openCourse(tester);
    await press(tester, 'Start Course');
  }

  testWidgets('opens in the app, with the learner signed in to the website', (
    tester,
  ) async {
    await openVerses(tester);
    expect(onLesson('The verses').hitTestable(), findsOneWidget);
    expect(openedPages, [pageOf(accounts, verses)]);
    expect(web().cookie, accounts.webSessions.single);
    expect(showsPage, isTrue);
  }, variant: bothPhones);

  testWidgets('in several languages is one page', (tester) async {
    final translated = FakeBlock.translated();
    contents.sections.first.parts.first.parts.first.parts
      ..clear()
      ..add(translated);
    await openVerses(tester);
    expect(openedPages, [pageOf(accounts, translated)]);
    expect(find.text('1 of 1'), findsNothing);

    // The page says it of the whole, and of the text in one language.
    await completeLesson(tester, accounts, translated);
    web().complete(contents.idOf(translated.parts.first));
    await tester.pumpAndSettle();
    expect(completedMark, findsOneWidget);
  });

  testWidgets('shows once it is there', (tester) async {
    web().loads = (_) => Loads.slowly;
    await openCourse(tester);
    await tester.tap(find.text('Start Course'));
    await letRequestsFinish(tester);
    expect(openedPages, hasLength(1));
    expect(showsPage, isFalse);
    web().say({'type': 'page', 'isLesson': true});
    await tester.pumpAndSettle();
    expect(showsPage, isTrue);
  });

  testWidgets('stops when the learner leaves it', (tester) async {
    await openVerses(tester);
    await tapAndWait(tester, find.byType(GoBack));
    expect(web().opened.last, 'about:blank');
  });

  testWidgets('is dark if the app is, though the phone is not', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openLearn(tester);
    await openProfile(tester);
    await choose(tester, 'Theme');
    await choose(tester, 'Dark');
    await tapAndWait(tester, find.text('Learn'));
    await tapAndWait(tester, find.text(currentCourse));
    await press(tester, 'Start Course');
    expect(web().ran.last, 'wbLesson.setDark(true)');
  });

  testWidgets('is dark or light as the phone is', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openVerses(tester);
    expect(web().ran.last, 'wbLesson.setDark(true)');

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(web().ran.last, 'wbLesson.setDark(false)');
  });

  group('a link', () {
    late FakeBrowser browser;
    setUp(() => browser = FakeBrowser.install());

    testWidgets('opens in the browser, also to our own site', (tester) async {
      await openVerses(tester);
      const links = [
        'https://example.org/buddhism?page=2',
        'https://staging.sherab.org/courses/course-v1:Demo/about',
        'mailto:teacher@example.org',
      ];
      for (final link in links) {
        expect(await web().press(link), isFalse);
      }
      expect(browser.opened, links);
      expect(showsPage, isTrue);
    });

    testWidgets('to another place on the page stays there', (tester) async {
      await openVerses(tester);
      expect(
        await web().press('${pageOf(accounts, verses)}#second-verse'),
        isTrue,
      );
      expect(browser.opened, isEmpty);
    });

    testWidgets('in a frame, such as a video, stays there', (tester) async {
      await openVerses(tester);
      expect(
        await web().press('https://example.org/video', inFrame: true),
        isTrue,
      );
      expect(browser.opened, isEmpty);
    });
  });

  group('without internet', () {
    testWidgets('says so, and opens once it is back', (tester) async {
      await openCourse(tester);
      lms.online = false;
      await press(tester, 'Start Course');
      expect(find.text(offline).hitTestable(), findsOneWidget);
      expect(showsPage, isFalse);

      lms.online = true;
      await press(tester, 'Try Again');
      expect(showsPage, isTrue);
    }, variant: bothPhones);

    testWidgets('says so too if only the page is missing', (tester) async {
      web().loads = (_) => Loads.nothing;
      await openVerses(tester);
      expect(find.text(offline).hitTestable(), findsOneWidget);

      web().loads = (_) => Loads.lesson;
      await press(tester, 'Try Again');
      expect(showsPage, isTrue);
    });
  });

  group('when the sign-in to the website is lost', () {
    for (final (what, answer) in [
      ('the server finds no lesson', Loads.otherPage),
      ('the server asks to sign in', Loads.signIn),
    ]) {
      testWidgets('and $what, the app signs in again', (tester) async {
        web().loads = (cookie) =>
            cookie == accounts.webSessions.first ? answer : Loads.lesson;
        await openVerses(tester);
        expect(accounts.webSessions, hasLength(2));
        expect(web().cookie, accounts.webSessions.last);
        expect(showsPage, isTrue);
      });
    }

    testWidgets('while it is open, the page repeats what it could not send', (
      tester,
    ) async {
      await openVerses(tester);
      web().ran.clear();
      web().say({'type': 'signedOut'});
      await letRequestsFinish(tester);
      expect(web().cookie, accounts.webSessions.last);
      expect(accounts.webSessions, hasLength(2));
      expect(web().ran, ['wbLesson.signedInAgain()']);
      expect(openedPages, hasLength(1));
    });
  });

  testWidgets('that the server does not have says that it went wrong', (
    tester,
  ) async {
    web().loads = (_) => Loads.otherPage;
    await openVerses(tester);
    expect(find.textContaining(wrong).hitTestable(), findsOneWidget);
    // Signing in again helps only once.
    expect(openedPages, hasLength(2));
    expect(showsPage, isFalse);
  });

  testWidgets('has a way to the browser if the web view is too old', (
    tester,
  ) async {
    final browser = FakeBrowser.install();
    web().loads = (_) => Loads.silently;
    await openVerses(tester);
    expect(find.text(wrong), findsOneWidget);
    await press(tester, 'Open in browser');
    expect(browser.opened.single, contains('/jump_to/'));
  });

  testWidgets('says the same if the server signs nobody in to the website', (
    tester,
  ) async {
    accounts.refusesWebSession = true;
    await openVerses(tester);
    expect(find.textContaining(wrong).hitTestable(), findsOneWidget);
    expect(openedPages, isEmpty);
  });

  testWidgets('loads again after an iPhone needed its memory', (tester) async {
    await openVerses(tester);
    web().crash();
    await letRequestsFinish(tester);
    expect(openedPages, hasLength(2));
    expect(showsPage, isTrue);
  });

  testWidgets('one sign-in to the website does for all lessons', (
    tester,
  ) async {
    await openVerses(tester);
    await press(tester, 'Next');
    expect(openedPages, hasLength(2));
    expect(accounts.webSessions, hasLength(1));
  });

  testWidgets('the sign-in to the website goes when the learner logs out', (
    tester,
  ) async {
    await openVerses(tester);
    await tapAndWait(tester, find.byType(GoBack));
    await tapAndWait(tester, find.byType(GoBack));
    expect(web().cookie, isNotNull);
    await openProfile(tester);
    await logOut(tester);
    await waitFor(tester, 'Server connected');
    await letRequestsFinish(tester);
    expect(web().cookie, isNull);
  });

  group('once the learner has read it', () {
    testWidgets('says so at once, and so does the course', (tester) async {
      useItsScreenReader(tester);
      await openVerses(tester);
      expect(completedMark, findsNothing);
      announced(tester);

      // The server takes its time to say so.
      contents.troubleWith = 'course_info';
      await completeLesson(tester, accounts, verses);
      expect(completedMark, findsOneWidget);
      final isTold = defaultTargetPlatform == TargetPlatform.iOS;
      expect(announced(tester), [if (isTold) 'Completed']);
      // Android's screen reader finds it by itself.
      expect(
        tester.getSemantics(completedMark),
        isSemantics(label: 'Completed', isLiveRegion: !isTold),
      );

      await tapAndWait(tester, find.byType(GoBack));
      await choose(tester, 'Content');
      await choose(tester, 'Getting started');
      expect(doneMark('The verses'), findsOneWidget);
      expect(doneMark('How to read'), findsNothing);
    }, variant: bothPhones);

    testWidgets('the counts follow when the learner comes back', (
      tester,
    ) async {
      await openVerses(tester);
      await completeLesson(tester, accounts, verses);
      await tapAndWait(tester, find.byType(GoBack));
      expect(
        find.text('You have completed 50% of the course progress'),
        findsOneWidget,
      );
      expect(find.text('Resume Course'), findsOneWidget);
    });

    group('and leaves before the server has said so', () {
      setUp(() => web().isSending = true);

      testWidgets('it still counts', (tester) async {
        await openVerses(tester);
        await press(tester, 'Next');
        web().isSending = false;
        expect(web().opened, isNot(contains('about:blank')));
        web().completeLate(contents.idOf(verses));
        await tester.pumpAndSettle();
        // Now nothing is left to wait for.
        expect(web().opened.last, 'about:blank');
        expect(completedMark, findsNothing);
        await press(tester, 'Prev');
        expect(completedMark, findsOneWidget);
      });

      testWidgets('it counts in the course too', (tester) async {
        await openVerses(tester);
        await tapAndWait(tester, find.byType(GoBack));
        contents.complete(verses);
        web().completeLate(contents.idOf(verses));
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        expect(
          find.text('You have completed 50% of the course progress'),
          findsOneWidget,
        );
      });

      testWidgets('it counts on the pages before the course too', (
        tester,
      ) async {
        // The current course is among all of them.
        await openLearn(tester);
        await tapAndWait(tester, find.textContaining('View All Courses'));
        await tapAndWait(tester, find.text(currentCourse).hitTestable());
        await press(tester, 'Start Course');
        for (var page = 0; page < 2; page++) {
          await tapAndWait(tester, find.byType(GoBack));
        }
        accounts.courses.current!['course_progress'] = {
          'assignments_completed': 21,
          'total_assignments_count': 37,
        };
        const counted = '21 of 37 assignments completed';
        web().completeLate(contents.idOf(verses));
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        // The card shows it in a picture.
        expect(find.bySemanticsLabel(RegExp(counted)), findsOneWidget);
        await tapAndWait(tester, find.byType(GoBack));
        expect(find.text(counted).hitTestable(), findsOneWidget);
      });

      testWidgets('it counts on the Learn tab too', (tester) async {
        await openVerses(tester);
        await tapAndWait(tester, find.byType(GoBack));
        await tapAndWait(tester, find.byType(GoBack));
        accounts.courses.current!['course_progress'] = {
          'assignments_completed': 21,
          'total_assignments_count': 37,
        };
        web().completeLate(contents.idOf(verses));
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        expect(find.text('21 of 37 assignments completed'), findsOneWidget);
      });

      testWidgets('its page does not wait for ever', (tester) async {
        await openVerses(tester);
        await press(tester, 'Next');
        web().isSending = false;
        expect(web().opened, isNot(contains('about:blank')));
        await tester.pump(const Duration(seconds: 20));
        expect(web().opened.last, 'about:blank');
      });
    });

    testWidgets('an answer from before does not undo it', (tester) async {
      await openVerses(tester);
      // The server says nothing of it yet.
      web().complete(contents.idOf(verses));
      await tapAndWait(tester, find.byType(GoBack));
      await choose(tester, 'Content');
      await choose(tester, 'Getting started');
      expect(doneMark('The verses'), findsOneWidget);
    });

    testWidgets('counts once, however often the page says so', (tester) async {
      contents.sections.first.parts.add(
        FakeBlock.subsection('Going further', isLocked: true, [
          FakeBlock.unit('Behind the lock', [FakeBlock.text()]),
        ]),
      );
      await openVerses(tester);
      await completeLesson(tester, accounts, verses);
      await letRequestsFinish(tester);
      final before = contents.asked.length;
      await completeLesson(tester, accounts, verses);
      await letRequestsFinish(tester);
      expect(contents.asked, hasLength(before));
    });

    testWidgets('what it unlocks opens, also before the app knows', (
      tester,
    ) async {
      final locked = FakeBlock.subsection('Going further', isLocked: true, [
        FakeBlock.unit('Behind the lock', [FakeBlock.text()]),
      ]);
      contents.sections.first.parts.add(locked);
      await openVerses(tester);
      await press(tester, 'Next');
      final last = contents.sections.first.parts.first.parts.last.parts.single;
      contents.holdsContents = Completer();
      locked.isLocked = false;
      await completeLesson(tester, accounts, last);
      await press(tester, 'Finish');
      final before = contents.asked.length;
      await tapWhileHeldBack(tester, find.text('Next section'));
      expect(onLesson('How to read'), findsOneWidget);
      contents.holdsContents!.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(onLesson('Behind the lock'), findsOneWidget);
      // It waited for the answer that was on its way.
      expect(contents.asked, hasLength(before + 1));
    });

    testWidgets('what it unlocks opens', (tester) async {
      final locked = FakeBlock.subsection(
        'Going further',
        isLocked: true,
        lockedBy: contents.sections.first.parts.first,
        [
          FakeBlock.unit('Behind the lock', [FakeBlock.text()]),
        ],
      );
      contents.sections.first.parts.add(locked);
      await openVerses(tester);
      await press(tester, 'Next');
      final last = contents.sections.first.parts.first.parts.last.parts.single;
      locked.isLocked = false;
      await completeLesson(tester, accounts, last);
      await letRequestsFinish(tester);
      await press(tester, 'Finish');
      await press(tester, 'Next section');
      expect(onLesson('Behind the lock'), findsOneWidget);
      expect(showsPage, isTrue);
    });

    testWidgets('the Learn tab asks how far the learner is', (tester) async {
      await openVerses(tester);
      await completeLesson(tester, accounts, verses);
      await tapAndWait(tester, find.byType(GoBack));
      accounts.courses.current!['course_progress'] = {
        'assignments_completed': 2,
        'total_assignments_count': 37,
      };
      await tapAndWait(tester, find.byType(GoBack));
      expect(find.text('2 of 37 assignments completed'), findsOneWidget);
    });
  });
}
