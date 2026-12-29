import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/l10n/texts.dart';

import '../auth/sign_in_steps.dart';
import '../fake_accounts.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

void main() {
  late FakeAccounts accounts;

  setUpAll(() {
    expect(
      Texts.supportedLocales,
      hasLength(4),
      reason: 'These tests need all four languages: make pull_translations',
    );
  });

  setUp(() async {
    useNewPhone();
    final lms = await FakeLms.start();
    accounts = FakeAccounts();
    lms.answer = accounts.answer;
  });

  /// What the Sign in button says, in the words of the translators.
  String signInButton(String language) {
    final text = lookupTexts(Locale(language)).coreSignInLogInBtn;
    if (language != 'en') expect(text, isNot('Sign in'));
    return text;
  }

  void setPhone(WidgetTester tester, List<Locale> languages) {
    tester.platformDispatcher.localesTestValue = languages;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  final phones = {
    'Tibetan': ([const Locale('bo', 'IN')], 'bo'),
    'Vietnamese': ([const Locale('vi', 'VN')], 'vi'),
    'Traditional Chinese': (
      [
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      ],
      'zh',
    ),
    'Simplified Chinese': (
      [
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'CN',
        ),
      ],
      'zh',
    ),
    'French': ([const Locale('fr', 'FR')], 'en'),
    'French, then Vietnamese': (
      [const Locale('fr', 'FR'), const Locale('vi', 'VN')],
      'vi',
    ),
  };
  for (final MapEntry(key: phone, value: (languages, expected))
      in phones.entries) {
    testWidgets('on a phone in $phone the app starts in "$expected"', (
      tester,
    ) async {
      setPhone(tester, languages);

      await openApp(tester, 'production');

      await waitFor(tester, signInButton(expected));
    });
  }

  testWidgets('follows the phone when its language changes', (tester) async {
    await openApp(tester, 'production');
    await waitFor(tester, 'Sign in');

    setPhone(tester, [const Locale('vi', 'VN')]);
    await tester.pumpAndSettle();

    expect(find.text(signInButton('vi')), findsOneWidget);
  });

  testWidgets('a visitor changes the language, and the app remembers it', (
    tester,
  ) async {
    await openApp(tester, 'production');
    await waitFor(tester, 'Sign in');

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếng Việt'));
    await tester.pumpAndSettle();

    expect(find.text(signInButton('vi')), findsOneWidget);
    expect(find.text('Tiếng Việt'), findsOneWidget);

    await openApp(tester, 'production');
    await waitFor(tester, signInButton('vi'));
  });

  testWidgets('a learner changes the language, and the server is told', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
    expect(accounts.languages.map((asked) => asked.$2).toSet(), {'en'});
    accounts.languages.clear();

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('繁體中文'));
    await tester.pumpAndSettle();
    final logOut = find.text(lookupTexts(const Locale('zh')).coreAlertLogout);
    await tester.ensureVisible(logOut);
    await tester.pumpAndSettle();
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: logOut),
    );
    await waitFor(tester, signInButton('zh'));
    await waitFor(tester, 'Server connected');
    await letRequestsFinish(tester);

    expect(accounts.languages, contains(('/oauth2/revoke_token/', 'zh-HK')));
  });

  testWidgets('dates have Tibetan names in Tibetan', (tester) async {
    setPhone(tester, [const Locale('bo')]);
    await openApp(tester, 'production');
    await waitFor(tester, signInButton('bo'));

    final labels = MaterialLocalizations.of(
      tester.element(find.text(signInButton('bo'))),
    );
    // Monday 28 December, as in Unicode's Tibetan language data.
    final date = labels.formatFullDate(DateTime(2026, 12, 28));
    expect(date, contains('ཟླ་བ་བཅུ་གཉིས་པ'));
    expect(date, contains('གཟའ་ཟླ་བ་'));
    expect(date, contains('2026'));
    expect(labels.formatMonthYear(DateTime(2026, 1)), contains('ཟླ་བ་དང་པོ'));
    expect(labels.formatDecimal(1200), '1,200');
  });
}
