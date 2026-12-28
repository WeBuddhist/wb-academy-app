import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/server/server_client.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import '../../fake_accounts.dart';
import '../../fake_lms.dart';
import '../../open_app.dart';

/// Tested on its own because no screen sends several requests at once yet.
/// Once My courses does, in stage 2, test it there instead.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('requests that find the sign-in expired share one renewal', () async {
    useNewPhone();
    final lms = await FakeLms.start();
    final accounts = FakeAccounts();
    lms.answer = accounts.answer;
    final client = ServerClient(
      AppSettings.forVersion('staging'),
      language: () => 'en',
    );
    await client.signIn({
      'grant_type': 'password',
      'username': 'tashi',
      'password': 'correct horse',
    });
    accounts.expireToken();

    final answers = await Future.wait([
      for (var i = 0; i < 5; i++) client.get('/api/mobile/v1/my_user_info'),
    ]);

    expect(answers, everyElement(containsPair('username', 'tashi')));
    expect(accounts.tokenRequests, hasLength(2));
  });
}
