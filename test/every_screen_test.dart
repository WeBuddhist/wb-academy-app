import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/l10n/texts.dart';

import 'fake_accounts.dart';
import 'fake_lms.dart';
import 'open_app.dart';
import 'wait_for.dart';

/// Opens every screen in every language, so that nothing is cut off or hard to
/// read. Add each new screen to the walk below.
void main() {
  setUp(() async {
    useNewPhone();
    final lms = await FakeLms.start();
    lms.answer = FakeAccounts().answer;
  });

  Future<void> walk(
    WidgetTester tester,
    Texts texts, {
    required bool measuresContrast,
  }) async {
    Future<void> check() async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (measuresContrast) {
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await check();
    }

    await openApp(tester, 'staging');
    await waitFor(tester, 'Server connected');
    await check();

    await tap(find.byIcon(Icons.language));
    await tap(find.byIcon(Icons.check));

    await tap(find.text(texts.coreSignInLogInBtn));
    await tap(find.byType(FilledButton));
    expect(
      find.text(texts.authorizationSignInEnterEmailOrUsername),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'tashi');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tap(find.byIcon(Icons.visibility_outlined));
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await waitFor(tester, texts.authorizationSignInWrongPassword);
    await check();

    await tester.enterText(find.byType(TextField).last, 'correct horse');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await waitFor(tester, texts.learnHello('Tashi Dolma བཀྲ་ཤིས།'));
    await letRequestsFinish(tester);
    await check();

    await tester.ensureVisible(find.byIcon(Icons.info_outline));
    await tester.tap(find.byIcon(Icons.info_outline));
    await waitFor(tester, 'Open edX translations');
    await check();
    await tap(find.widgetWithText(ListTile, 'Open edX translations'));
    // A phone shows one licence on a page of its own, a tablet beside the list.
    while (find.byType(BackButton).evaluate().isNotEmpty) {
      await tap(find.byType(BackButton));
    }

    await tap(find.byIcon(Icons.contrast));
    await tap(find.byIcon(Icons.check));

    await tap(find.text(texts.coreAlertLogout));
    await tap(find.text(texts.coreAlertCancel));
  }

  const screens = {
    'a small phone with large text': (Size(320, 568), 2.0),
    'a tablet': (Size(1024, 768), 1.0),
    'a tablet with large text': (Size(1024, 768), 2.0),
  };
  for (final locale in Texts.supportedLocales) {
    for (final brightness in Brightness.values) {
      for (final MapEntry(key: screen, value: (size, scale))
          in screens.entries) {
        testWidgets('in "$locale", ${brightness.name}, on $screen', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          final phone = tester.platformDispatcher;
          phone.textScaleFactorTestValue = scale;
          phone.platformBrightnessTestValue = brightness;
          phone.localesTestValue = [locale];
          addTearDown(tester.view.reset);
          addTearDown(phone.clearAllTestValues);

          await walk(
            tester,
            lookupTexts(locale),
            // Text that is half scrolled away can't be measured.
            measuresContrast: scale == 1,
          );
        });
      }
    }
  }
}
