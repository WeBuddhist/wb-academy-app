import 'package:flutter_test/flutter_test.dart';

import '../auth/sign_in_steps.dart';
import '../fake_accounts.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

void main() {
  setUp(() async {
    useNewPhone();
    (await FakeLms.start()).answer = FakeAccounts().answer;
  });

  testWidgets('a learner starts at their courses, with Profile beside them', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await letRequestsFinish(tester);

    // The tab, and the title of its page.
    expect(find.text('Learn'), findsNWidgets(2));
    expect(find.text('Log out'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text(tashi), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('Learn'), findsNWidgets(2));
  });
}
