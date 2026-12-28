/// Settings that differ between the local, staging and production versions.
///
/// Everything here is public: it ships inside the app and is in a public
/// repository. Never add a key, password or client secret.
class AppSettings {
  const AppSettings._({
    required this.appName,
    required this.server,
    required this.clientId,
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
        server: Uri.parse(
          localServer.isEmpty ? 'http://local.openedx.io:8000' : localServer,
        ),
        clientId: 'wb-academy-flutter-local',
        allowsHttp: true,
        showsServer: true,
      ),
      'staging' => AppSettings._(
        appName: 'WB Academy Staging',
        server: Uri.parse('https://staging.sherab.org'),
        clientId: 't4wl2xIDtveBhbB7uqSMGZ2EwTPpx6MEFGAgPyra',
        allowsHttp: false,
        showsServer: true,
      ),
      'production' => AppSettings._(
        appName: 'WB Academy',
        server: Uri.parse('https://webuddhistacademy.com'),
        clientId: null,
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

  /// Whether the app may use an unencrypted connection, which an Open edX on
  /// the developer's computer needs.
  final bool allowsHttp;

  /// Whether the app says which server it uses. Learners never see this.
  final bool showsServer;
}
