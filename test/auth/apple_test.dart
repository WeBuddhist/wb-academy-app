import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show BackButton;
import 'package:sign_in_with_apple_platform_interface/sign_in_with_apple_platform_interface.dart';

import '../fake_accounts.dart';
import '../fake_apple.dart';
import '../fake_google.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'field.dart';
import 'sign_in_steps.dart';

void main() {
  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeApple apple;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
    apple = FakeApple.install();
    FakeGoogle.install();
  });

  Future<void> continueWithApple(WidgetTester tester) async {
    // In every language.
    final button = find.textContaining('Apple');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
  }

  final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('a learner signs in with their Apple account', (tester) async {
    apple.picks = (
      email: 'tashi@example.org',
      givenName: 'Tashi',
      familyName: 'Dolma',
    );
    accounts.providerTokens[('apple-id', apple.token)] = 'tashi@example.org';

    await openSignInScreen(tester);
    await continueWithApple(tester);

    await waitForHome(tester);
  }, variant: iPhone);

  testWidgets('someone new only fills in what Apple left out', (tester) async {
    apple.picks = (
      email: 'pema@example.org',
      givenName: 'Pema',
      familyName: 'Lhamo',
    );
    await openSignInScreen(tester);
    await continueWithApple(tester);
    await waitFor(tester, 'Public Username');

    expect(textIn(tester, 'Full Name'), 'Pema Lhamo');
    expect(textIn(tester, 'Email'), 'pema@example.org');
  }, variant: iPhone);

  // What an iPhone's own formatter answers for the same names.
  for (final (language, givenName, familyName, name) in [
    ('en', '大文', '陳', '陳大文'),
    ('zh', '大文', '陳', '陳大文'),
    ('zh', 'Dawen', 'Chen', 'Chen Dawen'),
    ('vi', 'An', 'Nguyễn', 'Nguyễn An'),
    ('en', 'An', 'Nguyễn', 'An Nguyễn'),
    ('bo', 'བཀྲ་ཤིས་', 'སྒྲོལ་མ་', 'བཀྲ་ཤིས་ སྒྲོལ་མ་'),
  ]) {
    testWidgets('writes $name as its owner does, in "$language"', (
      tester,
    ) async {
      apple.picks = (
        email: 'pema@example.org',
        givenName: givenName,
        familyName: familyName,
      );
      await openSignInScreen(tester, language: language);
      await continueWithApple(tester);
      await waitFor(tester, 'pema@example.org');
      expect(find.text(name), findsOneWidget);
    }, variant: iPhone);
  }

  testWidgets('trying again keeps the name, which Apple tells only once', (
    tester,
  ) async {
    apple.picks = (
      email: 'pema@example.org',
      givenName: 'Pema',
      familyName: 'Lhamo',
    );
    await openSignInScreen(tester);
    await continueWithApple(tester);
    await waitFor(tester, 'Public Username');

    Future<void> tryAgain() async {
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await continueWithApple(tester);
      await waitFor(tester, 'Public Username');
    }

    await tryAgain();
    expect(textIn(tester, 'Full Name'), 'Pema Lhamo');

    // It belongs to that one account.
    apple.picks = (
      email: 'sonam@example.org',
      givenName: 'Sonam',
      familyName: 'Gyatso',
    );
    await tryAgain();
    expect(textIn(tester, 'Full Name'), isEmpty);
    expect(textIn(tester, 'Email'), 'sonam@example.org');

    // The app doesn't keep it once it is closed.
    await openSignInScreen(tester);
    apple.picks = (
      email: 'pema@example.org',
      givenName: 'Pema',
      familyName: 'Lhamo',
    );
    await continueWithApple(tester);
    await waitFor(tester, 'Public Username');
    expect(textIn(tester, 'Full Name'), isEmpty);
  }, variant: iPhone);

  testWidgets("closing Apple's window changes nothing", (tester) async {
    await openSignInScreen(tester);
    await continueWithApple(tester);
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsNothing);
    expect(accounts.tokenRequests, isEmpty);
  }, variant: iPhone);

  testWidgets('says so when Apple fails', (tester) async {
    apple.failure = const SignInWithAppleAuthorizationException(
      code: AuthorizationErrorCode.unknown,
      message: 'The operation could not be completed',
    );
    await openSignInScreen(tester);
    await continueWithApple(tester);
    await waitFor(tester, 'Something went wrong');
    expect(accounts.tokenRequests, isEmpty);

    lms.online = false;
    await continueWithApple(tester);
    await waitFor(tester, 'Slow or no internet connection');
  }, variant: iPhone);

  testWidgets(
    'only an iPhone offers it',
    (tester) async {
      await openSignInScreen(tester);
      expect(
        find.text('Continue with Apple'),
        defaultTargetPlatform == TargetPlatform.iOS
            ? findsOneWidget
            : findsNothing,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
