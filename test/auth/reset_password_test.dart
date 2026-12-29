import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../fake_accounts.dart';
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

  final emailField = field('Email');

  Future<void> openResetScreen(WidgetTester tester, {String typed = ''}) async {
    await openSignInScreen(tester);
    await tester.enterText(field('Email or username'), typed);
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, [String? email]) async {
    if (email != null) await tester.enterText(emailField, email);
    final button = find.widgetWithText(MainButton, 'Reset password');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('a learner asks for a reset email and goes back to sign in', (
    tester,
  ) async {
    await openResetScreen(tester, typed: 'tashi@example.org');
    await send(tester);

    await waitFor(tester, 'Check your email');
    expect(find.text('tashi@example.org'), findsOneWidget);
    expect(accounts.passwordResets, ['tashi@example.org']);

    await tester.tap(find.widgetWithText(MainButton, 'Sign in'));
    await tester.pumpAndSettle();
    await signIn(tester, username: 'tashi@example.org');
    await waitForHome(tester);
  });

  testWidgets('what the learner typed is only kept if it is an email', (
    tester,
  ) async {
    await openResetScreen(tester, typed: 'tashi');
    expect(find.text('tashi'), findsNothing);
  });

  testWidgets('something that is no email is pointed out without asking', (
    tester,
  ) async {
    await openResetScreen(tester);
    for (final typed in ['', 'tashi', 'tashi@example', 'ta shi@example.org']) {
      await send(tester, typed);
      expect(find.text('Invalid email address'), findsOneWidget);
    }
    expect(accounts.passwordResets, isEmpty);

    await tester.enterText(find.byType(TextBox), 'ta');
    await tester.pump();
    expect(find.text('Invalid email address'), findsNothing);

    await send(tester, ' tashi@example.org ');
    await waitFor(tester, 'Check your email');
    expect(accounts.passwordResets, ['tashi@example.org']);
  });

  testWidgets('a reset that is refused can be tried again', (tester) async {
    await openResetScreen(tester, typed: 'tashi@example.org');

    accounts.hadTooMany = true;
    await send(tester);
    await waitFor(
      tester,
      'Too many tries. Please try again later. It can take up to an hour.',
    );

    lms.online = false;
    await send(tester);
    await waitFor(tester, 'Slow or no internet connection');

    lms.online = true;
    accounts.hadTooMany = false;
    await send(tester);
    await waitFor(tester, 'Check your email');
  });

  testWidgets('a screen reader on an iPhone says what happened', (
    tester,
  ) async {
    useVoiceOver(tester);
    await openResetScreen(tester);
    await send(tester);
    await tester.pump();
    expect(announced(tester), ['Invalid email address']);

    await send(tester, 'tashi@example.org');
    await waitFor(tester, 'Check your email');
    await tester.pump();
    expect(announced(tester), ['Check your email']);
  });

  testWidgets('an answer the app does not know is no success', (tester) async {
    await openResetScreen(tester, typed: 'tashi@example.org');
    for (final (status, body) in [
      (500, '<h1>500</h1>'),
      (200, '<h1>Welcome to the hotel Wi-Fi</h1>'),
      (200, '{"success": false}'),
    ]) {
      lms.answer = (request) {
        request.response.statusCode = status;
        request.response.write(body);
        request.response.close();
      };
      await send(tester);
      await waitFor(tester, 'Something went wrong');
    }
  });

  testWidgets('leaving while the email is asked for does no harm', (
    tester,
  ) async {
    await openResetScreen(tester, typed: 'tashi@example.org');
    await send(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await letRequestsFinish(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Email or username'), findsOneWidget);
  });
}
