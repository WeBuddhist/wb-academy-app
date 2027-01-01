import 'dart:async';

import '../learner_store.dart';
import '../pictures/picture_store.dart';
import '../settings/app_settings.dart';
import '../web_pages.dart';
import 'server_connection.dart';
import 'sign_in_tokens.dart';
import 'token_store.dart';
import 'web_session.dart';

/// The server refused to give tokens. [reason] is its own short code, such as
/// `invalid_grant`, if it gave one.
class TokensRefused implements Exception {
  const TokensRefused(this.status, this.reason);

  final int status;
  final String? reason;

  /// Whether the server refuses the learner, and not this app or everyone.
  bool get isAboutLearner => reason == 'invalid_grant';
}

/// Talks to Open edX as the learner who is signed in, and keeps them signed in.
/// Also asks for what someone can have without signing in.
class ServerClient {
  ServerClient(
    this._settings, {
    required this._learnerStore,
    required this._pictures,
    required this._pages,
    required String Function() language,
  }) : _connection = ServerConnection(_settings.server, language: language);

  static const _tokensPath = '/oauth2/access_token';

  final AppSettings _settings;
  final ServerConnection _connection;
  final LearnerStore _learnerStore;
  final PictureStore _pictures;
  final WebPages _pages;
  final _store = TokenStore();
  final _ended = StreamController<void>.broadcast();

  SignInTokens? _tokens;
  Future<void>? _renewal;

  /// Changes when someone starts to sign in, gives up or logs out. Whatever
  /// the server still answers to an earlier attempt is then too late.
  Object _attempt = Object();

  /// Changes when a learner has signed in or logs out. What was asked for the
  /// one before may then no longer be kept.
  Object _stay = Object();

  /// Where the server is, for addresses that don't say so themselves.
  Uri get address => _connection.server;

  /// The same learner's sign-in to the website.
  late final webSession = WebSession(
    _pages,
    address,
    ask: () => _sendAsLearner('POST', '/oauth2/login/'),
  );

  /// Tells when the learner's sign-in has ended without them logging out.
  Stream<void> get signInEnded => _ended.stream;

  /// Finds out who was signed in when the app was last open, if anyone.
  Future<SignInTokens?> restore() async => _tokens = await _store.read();

  /// Signs in with [proof], such as a username and password. The server takes
  /// each kind of proof at its own [path].
  ///
  /// Throws [TokensRefused] or [ServerFailure]. It is
  /// [ServerFailure.signedOut] if this attempt was given up meanwhile.
  Future<SignInTokens> signIn(
    Map<String, String> proof, {
    String path = _tokensPath,
  }) async {
    final attempt = _attempt = Object();
    bool isTooLate() => !identical(attempt, _attempt);
    final tokens = await _requestTokens(proof, path: path);
    // Whoever was here before may not have logged out.
    if (!isTooLate()) await _forgetCourses();
    if (isTooLate()) {
      unawaited(_revoke(tokens));
      throw ServerFailure.signedOut;
    }
    _tokens = tokens;
    await _store.write(tokens);
    return tokens;
  }

  /// Gives up a [signIn] that is still waiting. Afterwards it does nothing.
  void cancelSignIn() => _attempt = Object();

  /// Works without internet too. The server is told if it can be reached.
  Future<void> signOut() async {
    final tokens = _tokens;
    await _forget();
    if (tokens != null) unawaited(_revoke(tokens));
  }

  /// Asks the server for [path] and returns the JSON of its answer.
  ///
  /// Throws [ServerFailure]. An expired sign-in is renewed first, and requests
  /// that find it expired together share that renewal.
  Future<Object?> get(String path) async =>
      (await _sendAsLearner('GET', path)).json ?? (throw ServerFailure.other);

  /// Sends [json] to the server at [path]. Throws [ServerFailure] if the server
  /// didn't take it in.
  Future<void> post(String path, {required Object json}) =>
      _sendAsLearner('POST', path, json: json);

  /// Like [get], but returns what [read] makes of the answer, and keeps the
  /// answer on the phone until the learner logs out.
  ///
  /// If [read] returns null, this isn't the answer the app asked for. The last
  /// good one then stays on the phone.
  ///
  /// If the server may have nothing at [path], [ifNotFound] is the answer then.
  Future<T> getAndKeep<T extends Object>(
    String path, {
    required T? Function(Object? json) read,
    Object? ifNotFound,
  }) async {
    final stay = _stay;
    Object? answer;
    try {
      answer = await get(path);
    } on ServerFailure catch (failure) {
      if (failure != ServerFailure.notFound || ifNotFound == null) rethrow;
      answer = ifNotFound;
    }
    // The learner logged out meanwhile, and nothing of theirs may stay.
    if (!identical(stay, _stay)) throw ServerFailure.signedOut;
    final result = read(answer) ?? (throw ServerFailure.other);
    await _learnerStore.writeAnswer(path, answer);
    return result;
  }

  /// What [getAndKeep] kept for [path], or null if there is nothing.
  Future<Object?> kept(String path) => _learnerStore.readAnswer(path);

  /// Sends what anyone may ask, such as for a new account, and returns the
  /// answer whatever its status. Throws [ServerFailure] if there is none.
  Future<ServerAnswer> sendAsVisitor(
    String method,
    String path, {
    Map<String, String>? form,
  }) => _connection.send(method, path, form: form);

  /// Returns a good answer, and throws [ServerFailure] for any other.
  Future<ServerAnswer> _sendAsLearner(
    String method,
    String path, {
    Object? json,
  }) async {
    Future<ServerAnswer> send(SignInTokens tokens) => _connection.send(
      method,
      path,
      headers: {'Authorization': 'JWT ${tokens.access}'},
      json: json,
    );
    final used = _tokens;
    if (used == null) throw ServerFailure.signedOut;
    var answer = await send(used);
    if (answer.status == 401) answer = await send(await _renewed(used));
    return switch (answer.status) {
      200 || 204 => answer,
      // Also what the server answers to a learner it knows but doesn't allow.
      401 || 403 => throw ServerFailure.notAllowed,
      404 => throw ServerFailure.notFound,
      _ => throw ServerFailure.other,
    };
  }

  /// What to use instead of [expired], for the same learner.
  Future<SignInTokens> _renewed(SignInTokens expired) async {
    if (identical(_tokens, expired)) {
      final renewal = _renewal ??= _renew(expired);
      try {
        await renewal;
      } finally {
        if (identical(_renewal, renewal)) _renewal = null;
      }
    }
    final tokens = _tokens;
    if (tokens == null || tokens.username != expired.username) {
      throw ServerFailure.signedOut;
    }
    return tokens;
  }

  Future<void> _renew(SignInTokens expired) async {
    final SignInTokens renewed;
    try {
      renewed = await _requestTokens({
        'grant_type': 'refresh_token',
        'refresh_token': expired.refresh,
      });
    } on TokensRefused catch (refusal) {
      if (!refusal.isAboutLearner) throw ServerFailure.other;
      if (identical(_tokens, expired)) {
        await _forget();
        _ended.add(null);
      }
      throw ServerFailure.signedOut;
    }
    if (!identical(_tokens, expired)) {
      // The learner logged out meanwhile.
      unawaited(_revoke(renewed));
      throw ServerFailure.signedOut;
    }
    _tokens = renewed;
    await _store.write(renewed);
  }

  Future<void> _forget() async {
    cancelSignIn();
    _tokens = null;
    _renewal = null;
    await _store.clear();
    await _forgetCourses();
  }

  Future<void> _forgetCourses() async {
    _stay = Object();
    await Future.wait([
      _learnerStore.clear(),
      _pictures.clear(),
      webSession.end(),
    ]);
  }

  Future<void> _revoke(SignInTokens tokens) async {
    try {
      await _connection.send(
        'POST',
        '/oauth2/revoke_token/',
        form: {
          'token': tokens.refresh,
          'token_type_hint': 'refresh_token',
          'client_id': ?_settings.clientId,
        },
      );
    } on ServerFailure {
      // The phone has forgotten it already.
    }
  }

  Future<SignInTokens> _requestTokens(
    Map<String, String> proof, {
    String path = _tokensPath,
  }) async {
    final answer = await _connection.send(
      'POST',
      path,
      form: {
        ...proof,
        'client_id': ?_settings.clientId,
        // Lesson pages only accept a sign-in that began with an asymmetric JWT.
        'token_type': 'jwt',
        'asymmetric_jwt': 'true',
      },
    );
    final json = answer.json;
    if (answer.status != 200) {
      final reason = json is Map ? json['error'] : null;
      throw TokensRefused(answer.status, reason is String ? reason : null);
    }
    return SignInTokens.fromJson(json) ?? (throw ServerFailure.other);
  }
}
