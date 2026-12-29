import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_google.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'field.dart';
import 'sign_in_steps.dart';

void main() {
  final staging = AppSettings.forVersion('staging');
  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeGoogle google;

  setUp(() async {
    useNewPhone();
    lms = await FakeLms.start();
    accounts = FakeAccounts();
    lms.answer = accounts.answer;
    google = FakeGoogle.install();
  });

  Future<void> continueWithGoogle(WidgetTester tester) async {
    final button = find.text('Continue with Google');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
  }

  Future<void> createAccount(WidgetTester tester) async {
    final button = find.widgetWithText(MainButton, 'Create account');
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('a learner signs in with their Google account', (tester) async {
    google.picks = (email: 'tashi@example.org', name: 'Tashi');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';

    await openSignInScreen(tester);
    await continueWithGoogle(tester);

    await waitForHome(tester);
  });

  testWidgets('and on an iPhone, where Google knows the app by its own ID', (
    tester,
  ) async {
    google.picks = (email: 'tashi@example.org', name: 'Tashi');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';

    await openSignInScreen(tester);
    await continueWithGoogle(tester);

    await waitForHome(tester);
    expect(google.app?.clientId, staging.googleIPhoneId);
    // Google refuses the website's ID here if it is from another project.
    expect(google.app?.serverClientId, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('someone new to the server only fills in what Google left out', (
    tester,
  ) async {
    google.picks = (email: 'pema@example.org', name: 'Pema Lhamo');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'pema@example.org';

    await openSignInScreen(tester);
    await continueWithGoogle(tester);

    await waitFor(tester, 'Public Username');
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This Google account is not linked with any WB Academy Staging '
        'account. Please register.',
      ),
      findsOneWidget,
    );
    expect(textIn(tester, 'Full Name'), 'Pema Lhamo');
    expect(textIn(tester, 'Email'), 'pema@example.org');
    expect(find.text('Password'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);

    await tester.enterText(field('Public Username'), 'pema');
    await createAccount(tester);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    expect(accounts.signUps.single, {
      'name': 'Pema Lhamo',
      'username': 'pema',
      'email': 'pema@example.org',
      'provider': 'google-oauth2',
      'access_token': 'google-token',
    });
  });

  testWidgets("closing Google's window changes nothing", (tester) async {
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await tester.pumpAndSettle();

    expect(accounts.tokenRequests, isEmpty);
    expect(find.text('Something went wrong'), findsNothing);
    await signIn(tester);
    await waitForHome(tester);
  });

  testWidgets('says so when Google fails', (tester) async {
    for (final failure in [
      const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError),
      PlatformException(code: 'com.google.GIDSignIn: -2'),
    ]) {
      google.failure = failure;
      await openSignInScreen(tester);
      await continueWithGoogle(tester);
      await waitFor(tester, 'Something went wrong');
    }
    expect(accounts.tokenRequests, isEmpty);
  });

  // An iPhone and an Android phone each say this in their own way, and neither
  // says it clearly.
  testWidgets('says so when Google fails without internet', (tester) async {
    for (final failure in [
      const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError),
      PlatformException(code: 'NSURLErrorDomain: -1009'),
    ]) {
      lms.online = true;
      google.failure = failure;
      await openSignInScreen(tester);
      lms.online = false;
      await continueWithGoogle(tester);
      await waitFor(tester, 'Slow or no internet connection');
      expect(find.text('Something went wrong'), findsNothing);
    }
  });

  testWidgets('says so when the server fails', (tester) async {
    google.picks = (email: 'tashi@example.org', name: 'Tashi');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';
    await openSignInScreen(tester);

    lms.online = false;
    await continueWithGoogle(tester);
    await waitFor(tester, 'Slow or no internet connection');

    lms.online = true;
    accounts.tokenAnswer = (status: 401, body: '{"error": "invalid_client"}');
    await continueWithGoogle(tester);
    await waitFor(tester, "This app can't sign in to the server right now");

    accounts
      ..tokenAnswer = null
      ..disabled.add('tashi');
    await continueWithGoogle(tester);
    await waitFor(
      tester,
      'Your account is disabled. Please contact customer support for '
      'assistance.',
    );

    accounts.disabled.clear();
    await continueWithGoogle(tester);
    await waitForHome(tester);
  });

  testWidgets('leaving while the server thinks signs nobody in', (
    tester,
  ) async {
    google.picks = (email: 'tashi@example.org', name: 'Tashi');
    accounts
      ..providerTokens[('google-oauth2', 'google-token')] = 'tashi@example.org'
      ..holdsTokens = Completer();
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);

    // Nothing else can be sent meanwhile.
    expect(tester.widget<TextBox>(field('Password')).enabled, isFalse);
    expect(
      tester
          .widget<MainButton>(find.byType(MainButton).hitTestable())
          .onPressed,
      isNull,
    );

    await tester.tap(find.byType(GoBack));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    accounts.holdsTokens!.complete();
    await waitUntil(tester, () => accounts.revoked.isNotEmpty);

    expect(accounts.revoked, ['refresh-1']);
    expect(home, findsNothing);
    expect(find.text('Server connected'), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('someone new who leaves meanwhile is not taken to sign up', (
    tester,
  ) async {
    google.picks = (email: 'pema@example.org', name: 'Pema Lhamo');
    accounts.holdsTokens = Completer();
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);

    await tester.tap(find.byType(GoBack));
    // The screen is still closing when the answer comes.
    await tester.pump();
    accounts.holdsTokens!.complete();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 1));
    }
    await tester.pumpAndSettle();

    expect(find.text('Server connected'), findsOneWidget);
    expect(find.byType(GoBack), findsNothing);
  });

  testWidgets('nothing of Google stays on the phone', (tester) async {
    google
      ..picks = (email: 'tashi@example.org', name: 'Tashi')
      ..asksFirst = true;
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await waitForHome(tester);

    expect(google.kept, isEmpty);
  });

  testWidgets('nor when the learner then says no to Google', (tester) async {
    google
      ..picks = (email: 'tashi@example.org', name: 'Tashi')
      ..asksFirst = true
      ..isRefused = true;
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsNothing);
    expect(google.kept, isEmpty);
  });

  testWidgets('a phone that fails to forget Google still signs in', (
    tester,
  ) async {
    google
      ..picks = (email: 'tashi@example.org', name: 'Tashi')
      ..forgetsBadly = true;
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';
    await openSignInScreen(tester);
    await continueWithGoogle(tester);

    await waitForHome(tester);
  });

  testWidgets('the sign-up screen offers it too', (tester) async {
    google.picks = (email: 'tashi@example.org', name: 'Tashi');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'tashi@example.org';
    await openSignInScreen(tester);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pump();
    await waitFor(tester, 'Public Username');
    await tester.pumpAndSettle();
    expect(field('Password'), findsOneWidget);

    await continueWithGoogle(tester);

    await waitForHome(tester);
  });

  testWidgets('a sign-up that Google no longer confirms can start again', (
    tester,
  ) async {
    google.picks = (email: 'pema@example.org', name: 'Pema Lhamo');
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await waitFor(tester, 'Public Username');
    await tester.enterText(field('Public Username'), 'pema');
    await createAccount(tester);

    await waitFor(
      tester,
      "We couldn't check your Google account. Please go back and try again.",
    );
    expect(textIn(tester, 'Public Username'), 'pema');
  });

  testWidgets('an account that was made but not entered can be used', (
    tester,
  ) async {
    google.picks = (email: 'pema@example.org', name: 'Pema Lhamo');
    accounts.providerTokens[('google-oauth2', 'google-token')] =
        'pema@example.org';
    await openSignInScreen(tester);
    await continueWithGoogle(tester);
    await waitFor(tester, 'Public Username');
    await tester.enterText(field('Public Username'), 'pema');
    accounts.tokenAnswer = (status: 400, body: '{"error": "invalid_grant"}');
    await createAccount(tester);
    await waitFor(tester, 'Your account is ready. Please sign in.');

    accounts.tokenAnswer = null;
    await continueWithGoogle(tester);
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
  });

  testWidgets('a version that Google does not know offers no Google', (
    tester,
  ) async {
    await openApp(tester, 'local');
    await waitFor(tester, 'Server connected');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Or'), findsNothing);
  });
}
