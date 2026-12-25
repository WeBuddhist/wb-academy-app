import 'package:flutter/services.dart';

import 'trial_server.dart';

/// Our native part next to the official web view. See `LessonPagePlugin.kt`
/// and `AppDelegate.swift`.
const lessonPageChannel = MethodChannel('wb_academy/lesson_page');

/// The learner's sign-in to the website, which lesson pages need.
///
/// It is kept until a page shows that it no longer works. A clock can't tell:
/// the server can end a session at any time.
class WebSession {
  WebSession(this._server);

  final TrialServer _server;
  String? _cookie;
  Future<void>? _renewal;

  /// Signs in, unless that already happened.
  Future<void> start() async {
    if (_cookie == null) await renew();
  }

  /// Gets a new session. Lessons that need one together share it.
  Future<void> renew() =>
      _renewal ??= _renew().whenComplete(() => _renewal = null);

  Future<void> _renew() async {
    final cookie = await _server.newWebSession();
    await _put(cookie);
    _cookie = cookie;
  }

  /// Only the session is copied. The page has its own `csrftoken`: replacing it
  /// would make the server refuse every answer from an open lesson.
  Future<void> _put(String cookie) => lessonPageChannel.invokeMethod<void>(
    'setCookie',
    {'url': _server.settings.server.origin, 'cookie': cookie},
  );

  // The three ways a sign-in gets lost, for the tester to try.

  Future<void> endOnServer() => _server.endWebSession(_cookie!);

  /// Only the session goes, as when it gets too old. The page's own
  /// `csrftoken` stays.
  Future<void> removeFromPhone() => _put(
    '${_cookie!.replaceAll(RegExp('; *(expires|max-age)=[^;]*', caseSensitive: false), '')}; Max-Age=0',
  );

  /// Spoils the signature at the end, as when the server changes its keys.
  Future<void> damage() =>
      _put(_cookie!.replaceFirst(RegExp(r'\|(?=[^|;]*(;|$))'), '|x'));
}
