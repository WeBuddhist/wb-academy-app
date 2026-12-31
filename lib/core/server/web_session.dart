import '../web_pages.dart';
import 'server_connection.dart';

/// The learner's sign-in to the website, inside the app. Lesson pages need it.
class WebSession {
  WebSession(this._pages, this._site, {required this._ask});

  final WebPages _pages;
  final Uri _site;

  /// Asks the server for a new one, for the learner who is signed in.
  final Future<ServerAnswer> Function() _ask;

  /// The last one, and whether it is there yet. Null until a page needs one.
  Future<void>? _last;
  bool _isThere = false;

  /// Changes when the learner logs out.
  Object _stay = Object();

  /// Signs the learner in. Does nothing if they are.
  ///
  /// Throws [ServerFailure].
  Future<void> open() async {
    final session = _last ??= _open();
    try {
      await session;
      if (identical(session, _last)) _isThere = true;
    } on ServerFailure {
      // The next page tries again.
      if (identical(session, _last)) _last = null;
      rethrow;
    }
  }

  /// The same, after a page showed that the last one no longer works. A clock
  /// can't tell: the server can end it at any time. Whoever asks while the app
  /// gets a new one shares that.
  Future<void> renew() {
    if (_isThere) _forget();
    return open();
  }

  /// Deletes it, with everything else that pages kept on the phone.
  Future<void> end() {
    _stay = Object();
    _forget();
    return _pages.clear();
  }

  void _forget() {
    _last = null;
    _isThere = false;
  }

  Future<void> _open() async {
    final stay = _stay;
    final answer = await _ask();
    // Only this one. A lesson has its own `csrftoken`: if that changes, the
    // server refuses everything that an open lesson sends.
    final cookie = answer.cookies
        // `lms_sessionid` on a local Open edX.
        .where((it) => it.split('=').first.endsWith('sessionid'))
        .firstOrNull;
    if (cookie == null) throw ServerFailure.other;
    // The learner logged out meanwhile.
    if (!identical(stay, _stay)) throw ServerFailure.signedOut;
    await _pages.setCookie(_site, cookie);
  }
}
