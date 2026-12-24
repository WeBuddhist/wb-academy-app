/// Settings that differ between the local, staging and production versions.
///
/// Everything here is public: it ships inside the app and is in a public
/// repository. Never add a key, password or client secret.
class AppSettings {
  const AppSettings._({
    required this.appName,
    required this.server,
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
        allowsHttp: true,
        showsServer: true,
      ),
      'staging' => AppSettings._(
        appName: 'WB Academy Staging',
        server: Uri.parse('https://staging.sherab.org'),
        allowsHttp: false,
        showsServer: true,
      ),
      'production' => AppSettings._(
        appName: 'WB Academy',
        server: Uri.parse('https://webuddhistacademy.com'),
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

  /// Whether the app may use an unencrypted connection, which an Open edX on
  /// the developer's computer needs.
  final bool allowsHttp;

  /// Whether the app says which server it uses. Learners never see this.
  final bool showsServer;
}
