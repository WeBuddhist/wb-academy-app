import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/learner_store.dart';
import 'package:wb_academy/core/pictures/picture_store.dart';
import 'package:wb_academy/core/server/server_client.dart';
import 'package:wb_academy/core/settings/app_settings.dart';
import 'package:wb_academy/core/web_pages.dart';

import '../../fake_accounts.dart';
import '../../fake_lms.dart';
import '../../open_app.dart';

/// Tested on its own because the requests of a screen only overlap by chance.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('requests that find the sign-in expired share one renewal', () async {
    useNewPhone();
    final lms = await FakeLms.start();
    final accounts = FakeAccounts();
    lms.answer = accounts.answer;
    final client = ServerClient(
      AppSettings.forVersion('staging'),
      learnerStore: LearnerStore(),
      pictures: PictureStore(),
      pages: WebPages(),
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
