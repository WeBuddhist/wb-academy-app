import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'fake_contents.dart';
import 'fake_courses.dart';
import 'fake_lms.dart';

/// The part of Open edX that knows learners. It begins with one account: Tashi,
/// whose password is `correct horse`.
///
/// It is as strict as the real server, so a mistake there shows up here. Its
/// answers were compared with staging's on 28 December 2026, except when Google
/// or Apple confirm an account. Those follow the server's code.
class FakeAccounts {
  final _accounts = [
    (
      username: 'tashi',
      email: 'tashi@example.org',
      password: 'correct horse',
      name: 'Tashi Dolma བཀྲ་ཤིས།',
    ),
  ];

  /// What whoever is signed in has joined.
  final courses = FakeCourses();

  /// What is in those courses.
  final contents = FakeContents();

  /// Whose account each token of Google or Apple is for, by the server's name for
  /// the company. The real server asks the company itself.
  final providerTokens = <(String backend, String token), String>{};

  /// The username of whoever signs in with each of those accounts.
  final linked = <(String backend, String email), String>{};

  /// The usernames of the accounts that staff switched off.
  final disabled = <String>{};

  /// The sign-up form, if it should differ from staging's.
  List<Map<String, Object?>>? signUpFields;

  /// The forms sent to make an account, in order.
  final signUps = <Map<String, String>>[];

  /// The forms sent to the sign-in address, in order.
  final tokenRequests = <Map<String, String>>[];

  /// The refresh tokens the app asked to end.
  final revoked = <String>[];

  /// The address of each request and the language it asked for. Leaves out
  /// pictures, which are the same in every language, and the check for testers,
  /// which isn't a request of the app itself.
  final languages = <(String, String?)>[];

  /// The addresses that asked for an email to reset their password.
  final passwordResets = <String>[];

  /// Whether the server had too many requests for a reset or a new account. It
  /// allows one reset a minute and sixty new accounts a week for each internet
  /// connection, and two resets an hour for each address.
  bool hadTooMany = false;

  /// How many requests were answered for the signed-in learner.
  int visits = 0;

  /// The cookies that sign the learner in to the website, in order.
  final webSessions = <String>[];

  /// Whether the server gives the learner no such cookie.
  bool refusesWebSession = false;

  /// Answers every request for a new token with this, whoever asks.
  ({int status, String body})? tokenAnswer;

  /// Whether the learner's sign-in can no longer be renewed.
  bool forgetsLearner = false;

  /// Whether the server refuses the learner even with a new token.
  bool allowsLearner = true;

  /// Holds back the answers to requests for a new token until it completes.
  Completer<void>? holdsTokens;

  ({String username, String email, String password, String name})? _signedIn;
  int _token = 0;
  String _validToken = '';
  String _refreshToken = '';

  /// Makes the app's current token expire.
  void expireToken() => _validToken = '';

  Future<void> answer(HttpRequest request) async {
    // Those of videos are on YouTube.
    if (request.uri.path.startsWith(FakeCourses.pictures) ||
        request.uri.path.startsWith('/vi/')) {
      return courses.answerPicture(request);
    }
    if (request.uri.path != '/heartbeat') {
      languages.add((
        request.uri.path,
        request.headers.value('accept-language'),
      ));
    }
    final sent = await utf8.decodeStream(request);
    // Like the real server, sees nothing in a form that doesn't say its length.
    final form = Uri.splitQueryString(request.contentLength > 0 ? sent : '');
    final response = request.response;
    switch (request.uri.path) {
      case '/heartbeat':
        break;
      case '/oauth2/access_token':
        tokenRequests.add(form);
        final (:status, :body) = tokenAnswer ?? _newTokens(form);
        await FakeLms.holdBack(holdsTokens);
        response
          ..statusCode = status
          ..write(body);
      case '/oauth2/exchange_access_token/google-oauth2/' ||
          '/oauth2/exchange_access_token/apple-id/':
        tokenRequests.add(form);
        final (:status, :body) =
            tokenAnswer ?? _exchange(request.uri.pathSegments[2], form);
        await FakeLms.holdBack(holdsTokens);
        response
          ..statusCode = status
          ..write(body);
      case '/oauth2/login/':
        if (request.method != 'POST' || !_isSignedIn(request)) {
          _refuse(response);
        } else if (refusesWebSession) {
          response.statusCode = HttpStatus.unauthorized;
          response.write('{"error_code": "non_supported_token"}');
        } else {
          final session = _newWebSession();
          response.statusCode = HttpStatus.noContent;
          response.headers
            ..add('set-cookie', 'csrftoken=fake; Path=/')
            ..add('set-cookie', session);
        }
      case '/oauth2/revoke_token/':
        revoked.add(form['token'] ?? '');
        if (form['token'] == _refreshToken) forgetsLearner = true;
      case '/user_api/v1/account/registration/':
        response.write(
          jsonEncode({
            'fields': _signUpFields(request.headers.value('accept-language')),
          }),
        );
      case '/api/user/v1/account/registration/':
        signUps.add(form);
        final (:status, :body) = _newAccount(form);
        response
          ..statusCode = status
          ..write(jsonEncode(body));
      case '/password_reset/':
        if (hadTooMany) {
          response.statusCode = HttpStatus.forbidden;
          response.write(
            '{"success": false, "value": "Your previous request is in '
            'progress, please try again in a few moments."}',
          );
        } else {
          // The same answer whether or not someone has this address.
          passwordResets.add(form['email'] ?? '');
          response.write('{"success": true, "value": "<h2>Done</h2>"}');
        }
      case '/api/mobile/v1/my_user_info':
        if (_isSignedIn(request)) {
          visits++;
          response.statusCode = HttpStatus.found;
          response.headers.set('location', '/api/mobile/v1/users/tashi');
        } else {
          _refuse(response);
        }
      case '/api/mobile/v1/users/tashi':
        response.write('{"username": "tashi", "name": "Tashi Dolma"}');
      case '/api/completion/v1/completion-batch':
        if (!_isSignedIn(request)) {
          _refuse(response);
        } else if (request.contentLength <= 0 ||
            request.headers.contentType?.mimeType != 'application/json') {
          // As the real one does when it sees no body.
          response.statusCode = HttpStatus.forbidden;
        } else {
          await contents.answerReport(request, jsonDecode(sent));
        }
      case final path when FakeContents.isTranscript(path):
        await contents.answerWithTranscript(request);
      case final path when path == FakeCourses.path(_signedIn?.username):
        if (_isSignedIn(request)) {
          await courses.answer(request);
        } else {
          _refuse(response);
        }
      case final path when FakeContents.isFor(path, _signedIn?.username):
        if (_isSignedIn(request)) {
          await contents.answer(request);
        } else {
          _refuse(response);
        }
      default:
        response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  /// With the same characters as the real one. Flutter's own way to give a
  /// cookie to a web view changes them.
  String _newWebSession() {
    final session =
        'sessionid=1|fake${webSessions.length}|aBcD|"IjE:1vX:s=="; '
        'HttpOnly; Max-Age=1209600; Path=/; SameSite=Lax';
    webSessions.add(session);
    return session;
  }

  bool _isSignedIn(HttpRequest request) =>
      allowsLearner &&
      _validToken.isNotEmpty &&
      request.headers.value('authorization') == 'JWT $_validToken';

  void _refuse(HttpResponse response) => response
    ..statusCode = HttpStatus.unauthorized
    ..write('{"error_code": "token_expired"}');

  List<Object?> _signUpFields(String? language) {
    if (signUpFields case final fields?) return fields;
    final form = File('test/sign_up_forms/$language.json').readAsStringSync();
    return (jsonDecode(form) as Map)['fields'] as List<Object?>;
  }

  ({int status, Map<String, Object?> body}) _newAccount(
    Map<String, String> form,
  ) {
    if (hadTooMany) {
      return (status: 403, body: {'error_code': 'forbidden-request'});
    }
    List<Object?> says(String message) => [
      {'user_message': message},
    ];
    // Drops the spaces around every answer, even around a password.
    String sent(String name) => (form[name] ?? '').trim();

    // Looks for these before anything else.
    final taken = {
      if (_accounts.any((account) => account.email == sent('email')))
        'email': says('This email is already associated with an account'),
      if (_accounts.any((account) => account.username == sent('username')))
        'username': says('It looks like this username is already taken'),
    };
    if (taken.isNotEmpty) {
      return (
        status: 409,
        body: {...taken, 'error_code': 'duplicate-email-username'},
      );
    }
    final provider = form['provider'];
    final wrong = {
      if (!RegExp(r'^[\w-]{2,30}$').hasMatch(sent('username')))
        'username': says('Usernames can only contain letters and numerals'),
      if (!sent('email').contains('@'))
        'email': says('A properly formatted e-mail is required'),
      // Makes up a password for someone who joins with another account.
      if (provider == null && sent('password').length < 8)
        'password': says('This password is too short.'),
      if (provider == null && sent('password') == 'password')
        'password': says('This password is too common.'),
      if (sent('name').isEmpty)
        'name': says('Your legal name must be a minimum of one character long'),
      if (sent('goals') == '?') 'goals': says('Tell us a little more'),
      for (final field in signUpFields ?? <Map<String, Object?>>[])
        if (field['required'] == true && sent('${field['name']}').isEmpty)
          '${field['name']}': says('You are missing this'),
    };
    if (wrong.isNotEmpty) {
      return (status: 400, body: {...wrong, 'error_code': 'validation-error'});
    }
    if (provider != null) {
      final email = providerTokens[(provider, form['access_token'])];
      if (email == null || linked.containsKey((provider, email))) {
        return (
          status: 400,
          body: {
            'access_token': says('The provided access_token is not valid.'),
            'error_code': email == null
                ? 'tpa-invalid-access-token'
                : 'tpa-token-already-associated',
          },
        );
      }
      linked[(provider, email)] = sent('username');
    }
    _accounts.add((
      username: sent('username'),
      email: sent('email'),
      password: sent('password'),
      name: sent('name'),
    ));
    return (status: 200, body: {'success': true});
  }

  ({int status, String body}) _exchange(
    String backend,
    Map<String, String> form,
  ) {
    if (form['client_id'] == null) {
      return (status: 400, body: '{"error": "invalid_request"}');
    }
    final email = providerTokens[(backend, form['access_token'])];
    // Someone with the same email is the same learner.
    final username =
        linked[(backend, email)] ??
        _accounts
            .where((account) => account.email == email)
            .firstOrNull
            ?.username;
    if (email == null || username == null) {
      // The same answer for a bad token and for someone new.
      return (
        status: 400,
        body:
            '{"error": "invalid_grant", '
            '"error_description": "access_token is not valid"}',
      );
    }
    if (disabled.contains(username)) {
      return (status: 403, body: '{"error": "account_disabled"}');
    }
    linked[(backend, email)] = username;
    _signedIn = _accounts.firstWhere((account) => account.username == username);
    return _tokensForLearner(form);
  }

  ({int status, String body}) _newTokens(Map<String, String> form) {
    if (form['client_id'] == null) {
      return (status: 400, body: '{"error": "unsupported_grant_type"}');
    }
    if (form['grant_type'] == 'password') {
      _signedIn = _accounts
          .where(
            (account) =>
                {account.username, account.email}.contains(form['username']) &&
                account.password == form['password'],
          )
          .firstOrNull;
    } else if (form['refresh_token'] != _refreshToken || forgetsLearner) {
      _signedIn = null;
    }
    return _tokensForLearner(form);
  }

  ({int status, String body}) _tokensForLearner(Map<String, String> form) {
    // The real server gives another kind of token, which opens no lessons.
    if (form['token_type'] != 'jwt' || form['asymmetric_jwt'] != 'true') {
      return (status: 400, body: '{"error": "unsupported_grant_type"}');
    }
    final learner = _signedIn;
    if (learner == null) {
      return (status: 400, body: '{"error": "invalid_grant"}');
    }
    _token++;
    forgetsLearner = false;
    final claims = {
      'preferred_username': learner.username,
      'name': learner.name,
      'version': _token,
    };
    // A JWT leaves out the padding at the end.
    final payload = base64Url
        .encode(utf8.encode(jsonEncode(claims)))
        .replaceAll('=', '');
    _validToken = 'header.$payload.signature';
    _refreshToken = 'refresh-$_token';
    return (
      status: 200,
      body: jsonEncode({
        'access_token': _validToken,
        'refresh_token': _refreshToken,
      }),
    );
  }
}
