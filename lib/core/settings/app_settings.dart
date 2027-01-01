import 'package:flutter/foundation.dart';

/// Settings that differ between the local, staging and production versions.
///
/// Everything here is public: it ships inside the app and is in a public
/// repository. Never add a key, password or client secret.
class AppSettings {
  const AppSettings._({
    required this.appName,
    required this.appId,
    required this.server,
    required this.clientId,
    required this.googleServerId,
    required this.googleIPhoneId,
    required this.offersApple,
    required this.allowsHttp,
    required this.showsServer,
  });

  /// Settings for the version the app was built as.
  ///
  /// [localServer] replaces the address in the local version only, for a real
  /// iPhone that reaches the developer's computer through a tunnel.
  factory AppSettings.forVersion(String? version, {String localServer = ''}) {
    return switch (version) {
      'local' => AppSettings._(
        appName: 'WB Academy Local',
        appId: 'org.webuddhist.academy.local',
        server: Uri.parse(
          localServer.isEmpty ? 'http://local.openedx.io:8000' : localServer,
        ),
        clientId: 'wb-academy-flutter-local',
        googleServerId: null,
        googleIPhoneId: null,
        offersApple: false,
        allowsHttp: true,
        showsServer: true,
      ),
      'staging' => AppSettings._(
        appName: 'WB Academy Staging',
        appId: 'org.webuddhist.academy.staging',
        server: Uri.parse('https://staging.sherab.org'),
        clientId: 't4wl2xIDtveBhbB7uqSMGZ2EwTPpx6MEFGAgPyra',
        googleServerId:
            '876675082745-unuv1l1cl2onqe46jme6gopp07ieps4i'
            '.apps.googleusercontent.com',
        googleIPhoneId:
            '716647963818-sai0h8pp0arkflv9jjstp7c7fs6p2qi5'
            '.apps.googleusercontent.com',
        offersApple: true,
        allowsHttp: false,
        showsServer: true,
      ),
      'production' => AppSettings._(
        appName: 'WB Academy',
        appId: defaultTargetPlatform == TargetPlatform.iOS
            ? 'org.sherab.app.stage'
            : 'org.sherab.app',
        server: Uri.parse('https://webuddhistacademy.com'),
        clientId: null,
        googleServerId: null,
        googleIPhoneId: null,
        offersApple: false,
        allowsHttp: false,
        showsServer: false,
      ),
      _ => throw ArgumentError.value(
        version,
        'version',
        'Build the app with --flavor local, staging or production',
      ),
    };
  }

  final String appName;

  /// What the stores call this app. Each phone's project says it again.
  final String appId;
  final Uri server;

  /// The page that says what happens with a learner's details.
  Uri get privacyPage => server.resolve('/privacy');

  /// Names this app to the server when someone signs in. It is not a secret:
  /// every installed copy contains it, and it opens nothing without a learner's
  /// own password.
  ///
  /// Production has none until its sign-in application is created, which must
  /// happen before the beta.
  final String? clientId;

  /// Names a website to Google, which an Android phone needs to ask for a Google
  /// account. It must be in the same Google project as the Android app. Without
  /// it, the app doesn't offer Google there.
  final String? googleServerId;

  /// Names the iPhone app to Google. Without it, the app doesn't offer Google
  /// there.
  final String? googleIPhoneId;

  /// Whether the iPhone app offers Apple. The server must then accept the app's
  /// ID, in its `AUDIENCE` setting for Apple.
  final bool offersApple;

  /// Whether the app may use an unencrypted connection, which an Open edX on
  /// the developer's computer needs.
  final bool allowsHttp;

  /// Whether the app says which server it uses. Learners never see this.
  final bool showsServer;
}
