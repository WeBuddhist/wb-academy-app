import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/problem_text.dart';

import '../both_phones.dart';
import '../easy_to_tap.dart';
import '../fake_accounts.dart';
import '../fake_courses.dart' show currentCourse;
import '../fake_lms.dart';
import '../open_app.dart';
import '../voice_over.dart';
import '../wait_for.dart';
import 'field.dart';
import 'sign_in_steps.dart';

void main() {
  late FakeLms lms;
  late FakeAccounts accounts;

  setUp(() async {
    useNewPhone();
    lms = await FakeLms.start();
    accounts = FakeAccounts();
    lms.answer = accounts.answer;
  });

  testWidgets('a learner signs in and is greeted by name', (tester) async {
    await openSignInScreen(tester);
    await signIn(tester, username: ' tashi@example.org ');

    await waitForHome(tester);
    await tester.pumpAndSettle();

    expect(find.text('Password'), findsNothing);
    expect(accounts.tokenRequests.single['username'], 'tashi@example.org');
  });

  testWidgets('a wrong password says so and keeps the username', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester, password: 'wrong');

    await waitFor(tester, 'Wrong email, username or password');
    expect(find.text('tashi'), findsOneWidget);

    await signIn(tester);
    await waitForHome(tester);
  });

  testWidgets('and says so in the language of the learner', (tester) async {
    for (final language in ['bo', 'zh', 'vi']) {
      await openSignInScreen(tester, language: language);
      await tester.enterText(find.byType(TextBox).first, 'tashi');
      await tester.enterText(find.byType(TextBox).last, 'wrong');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);
      await letRequestsFinish(tester);
      accounts.tokenRequests.clear();

      expect(find.byType(ProblemText), findsOneWidget);
      expect(find.text('Wrong email, username or password'), findsNothing);
    }
  });

  testWidgets('empty fields are pointed out without asking the server', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester, username: ' ', password: '');

    expect(find.text('Enter your email or username'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(accounts.tokenRequests, isEmpty);
  });

  testWidgets('a mistake is gone once the learner corrects it', (tester) async {
    await openSignInScreen(tester);
    await signIn(tester, username: '', password: '');

    await tester.enterText(field('Email or username'), 't');
    await tester.pump();
    expect(find.text('Enter your email or username'), findsNothing);
    expect(find.text('Enter your password'), findsOneWidget);

    await signIn(tester, password: 'wrong');
    await waitFor(tester, 'Wrong email, username or password');
    await tester.enterText(field('Password'), 'wron');
    await tester.pump();
    expect(find.text('Wrong email, username or password'), findsNothing);
  });

  testWidgets('no internet is not blamed on the password', (tester) async {
    await openSignInScreen(tester);
    lms.online = false;
    await signIn(tester);
    await waitFor(tester, 'Slow or no internet connection');

    lms.online = true;
    await signIn(tester);
    await waitForHome(tester);
  });

  testWidgets('a server that never answers gives up in the end', (
    tester,
  ) async {
    await openSignInScreen(tester);
    lms.answer = (request) {};
    await signIn(tester);
    // Real time for the request to arrive, then the app's own time limit.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 30));

    await waitFor(tester, 'Slow or no internet connection');
  });

  const appRefused = "This app can't sign in to the server right now";
  for (final (status, body, message) in [
    (400, '{"error": "invalid_client"}', appRefused),
    (401, '{"error": "invalid_client"}', appRefused),
    (400, '{"error": "unsupported_grant_type"}', appRefused),
    (429, '<h1>429</h1>', 'Too many tries. Wait a minute, then try again'),
    (403, '<h1>403</h1>', 'Something went wrong'),
    (500, '<h1>500</h1>', 'Something went wrong'),
    (200, '<h1>Welcome to the hotel Wi-Fi</h1>', 'Something went wrong'),
    (200, '{"access_token": "short"}', 'Something went wrong'),
  ]) {
    testWidgets('the answer $status $body is not blamed on the password', (
      tester,
    ) async {
      accounts.tokenAnswer = (status: status, body: body);
      await openSignInScreen(tester);
      await signIn(tester);

      await waitFor(tester, message);
    });
  }

  testWidgets('pressing twice signs in once', (tester) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await tester.tap(find.byType(MainButton), warnIfMissed: false);

    await waitForHome(tester);
    expect(accounts.tokenRequests, hasLength(1));
  });

  testWidgets('leaving while signing in does no harm', (tester) async {
    await openSignInScreen(tester);
    lms.answer = (request) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      request.response.close();
    };
    await signIn(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await letRequestsFinish(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('a screen reader on an iPhone says what is wrong', (
    tester,
  ) async {
    useVoiceOver(tester);
    await openSignInScreen(tester);
    await signIn(tester, username: '', password: '');
    await tester.pump();
    expect(announced(tester), ['Enter your email or username']);
    await signIn(tester, password: '');
    await tester.pump();
    expect(announced(tester), ['Enter your password']);

    await signIn(tester, password: 'wrong');
    await waitFor(tester, 'Wrong email, username or password');
    await tester.pump();
    expect(announced(tester), ['Wrong email, username or password']);
  });

  testWidgets('the keyboard leaves a visible password as it was typed', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await tester.tap(iconAction('Show password'));
    await tester.pump();
    await tester.showKeyboard(field('Password'));

    final keyboard = tester.testTextInput.setClientArgs!;
    expect(keyboard['smartQuotesType'], '0');
    expect(keyboard['smartDashesType'], '0');
    expect(keyboard['autocorrect'], isFalse);
    expect(keyboard['enableSuggestions'], isFalse);
  }, variant: bothPhones);

  testWidgets('a learner can see the password they typed', (tester) async {
    await openSignInScreen(tester);
    bool hidden() => tester
        .widget<EditableText>(
          find.descendant(
            of: field('Password'),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;
    expect(hidden(), isTrue);

    await tester.tap(iconAction('Show password'));
    await tester.pump();
    expect(hidden(), isFalse);

    await tester.tap(iconAction('Hide password'));
    await tester.pump();
    expect(hidden(), isTrue);
  }, variant: bothPhones);

  testWidgets('while signing in, only the way back can be pressed', (
    tester,
  ) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    accounts.holdsTokens = Completer();
    await signIn(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);
    await tester.pump();

    for (final button in [
      find.byType(MainButton),
      iconAction('Show password'),
      find.widgetWithText(LinkButton, 'Forgot password?'),
      find.widgetWithText(LinkButton, 'Create account'),
    ]) {
      expect(
        tester.getSemantics(button),
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
        reason: '$button',
      );
    }

    accounts.holdsTokens!.complete();
    await waitForHome(tester);
    expect(accounts.tokenRequests, hasLength(1));
  }, variant: bothPhones);

  testWidgets('leaving while signing in cancels it', (tester) async {
    await openSignInScreen(tester);
    accounts.holdsTokens = Completer();
    await signIn(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();

    accounts.holdsTokens!.complete();
    await waitUntil(tester, () => accounts.revoked.isNotEmpty);
    await letRequestsFinish(tester);

    expect(home, findsNothing);
    expect(accounts.revoked, ['refresh-1']);
  });

  testWidgets('a late answer changes nothing for who signed in since', (
    tester,
  ) async {
    await openSignInScreen(tester);
    final late = accounts.holdsTokens = Completer();
    await signIn(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    accounts.holdsTokens = null;
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await signIn(tester);
    await waitForHome(tester);

    late.complete();
    await waitUntil(tester, () => accounts.revoked.isNotEmpty);
    await letRequestsFinish(tester);
    expect(accounts.revoked, ['refresh-1']);

    // Their courses are still on the phone.
    lms.online = false;
    await openApp(tester, 'staging');
    await letRequestsFinish(tester);
    await tester.tap(tabs.first);
    await tester.pumpAndSettle();
    expect(find.text(currentCourse), findsOneWidget);

    lms.online = true;
    accounts.expireToken();
    await openApp(tester, 'staging');
    await waitForHome(tester);
    expect(accounts.tokenRequests.last['refresh_token'], 'refresh-2');
  });

  for (final (screen, size, textScale) in [
    ('a small phone with very large text', const Size(320, 480), 3.0),
    ('a phone held sideways', const Size(844, 390), 1.0),
    ('a tablet', const Size(820, 1180), 1.0),
    ('a tablet held sideways with large text', const Size(1180, 820), 2.0),
  ]) {
    testWidgets('fits $screen, and works with a screen reader', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();

      Future<void> check() async {
        expect(tester.takeException(), isNull);
        await expectEasyToTap(tester);
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await openApp(tester, 'staging');
      await waitFor(tester, 'Server connected');
      await check();

      await tap(find.text('Sign in'));
      await tap(find.byType(MainButton));
      expect(find.text('Enter your password'), findsOneWidget);
      await check();

      await signIn(tester);
      await waitForHome(tester);
      await check();

      await tap(find.text('Log out', skipOffstage: false));
      await check();
      semantics.dispose();
    });
  }
}
