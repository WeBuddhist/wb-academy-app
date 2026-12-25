import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

void main() {
  test('staging and production only use encrypted connections', () {
    for (final version in ['staging', 'production']) {
      expect(AppSettings.forVersion(version).server.scheme, 'https');
    }
  });

  test('a personal address changes the local version only', () {
    const tunnel = 'https://tunnel.example';

    Uri serverFor(String version) =>
        AppSettings.forVersion(version, localServer: tunnel).server;

    expect(serverFor('local'), Uri.parse(tunnel));
    expect(serverFor('staging'), AppSettings.forVersion('staging').server);
    expect(
      serverFor('production'),
      AppSettings.forVersion('production').server,
    );
  });

  test('each server has its own sign-in application', () {
    expect(
      AppSettings.forVersion('staging').clientId,
      isNot(AppSettings.forVersion('local').clientId),
    );
    // Not created yet. It is needed before the beta.
    expect(AppSettings.forVersion('production').clientId, isNull);
  });

  test('an unnamed version is refused instead of guessing a server', () {
    expect(() => AppSettings.forVersion(null), throwsArgumentError);
    expect(() => AppSettings.forVersion('prod'), throwsArgumentError);
  });
}
