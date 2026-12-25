import 'dart:io';

import '../settings/app_settings.dart';

/// Refuses unencrypted requests made with Dart's [HttpClient], including
/// redirects and requests made by packages. Web views and native code follow
/// Android's and iOS's own rules instead.
///
/// Not covered, so check for these when adding a package:
/// - a client that sets its own `findProxy`, which replaces this rule;
/// - raw sockets;
/// - a new isolate, which doesn't inherit this and must set it again.
class HttpsOnly extends HttpOverrides {
  HttpsOnly._(this._previous);

  /// Applies this rule from now on, unless [settings] allows unencrypted
  /// connections. Call it before the app starts.
  static void enforce(AppSettings settings) {
    if (settings.allowsHttp) return;
    HttpOverrides.global = HttpsOnly._(HttpOverrides.current);
  }

  final HttpOverrides? _previous;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client =
        _previous?.createHttpClient(context) ?? super.createHttpClient(context);
    // Dart asks for a proxy before every request and every redirect, so this
    // is the one place that sees them all.
    return client
      ..findProxy = (url) {
        if (!url.isScheme('https')) {
          throw HttpException('Unencrypted connection refused', uri: url);
        }
        return 'DIRECT';
      };
  }
}
