import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The part of Open edX that signs learners in, with one account: Tashi, whose
/// password is `correct horse`.
///
/// It is as strict as the real server, so a mistake there shows up here. Its
/// answers were compared with staging's on 28 December 2026.
class FakeAccounts {
  /// The forms sent to the sign-in address, in order.
  final tokenRequests = <Map<String, String>>[];

  /// The refresh tokens the app asked to end.
  final revoked = <String>[];

  /// The address of each request and the language it asked for. Leaves out the
  /// check for testers, which isn't a request of the app itself.
  final languages = <(String, String?)>[];

  /// How many requests were answered for the signed-in learner.
  int visits = 0;

  /// Answers every request for a new token with this, whoever asks.
  ({int status, String body})? tokenAnswer;

  /// Whether the learner's sign-in can no longer be renewed.
  bool forgetsLearner = false;

  /// Whether the server refuses the learner even with a new token.
  bool allowsLearner = true;

  /// Holds back the answers to requests for a new token until it completes.
  Completer<void>? holdsTokens;

  int _token = 0;
  String _validToken = '';
  String _refreshToken = '';

  /// Makes the app's current token expire.
  void expireToken() => _validToken = '';

  Future<void> answer(HttpRequest request) async {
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
        await holdsTokens?.future;
        response
          ..statusCode = status
          ..write(body);
      case '/oauth2/revoke_token/':
        revoked.add(form['token'] ?? '');
        if (form['token'] == _refreshToken) forgetsLearner = true;
      case '/api/mobile/v1/my_user_info':
        if (allowsLearner &&
            _validToken.isNotEmpty &&
            request.headers.value('authorization') == 'JWT $_validToken') {
          visits++;
          response.statusCode = HttpStatus.found;
          response.headers.set('location', '/api/mobile/v1/users/tashi');
        } else {
          response.statusCode = HttpStatus.unauthorized;
          response.write('{"error_code": "token_expired"}');
        }
      case '/api/mobile/v1/users/tashi':
        response.write('{"username": "tashi", "name": "Tashi Dolma"}');
      default:
        response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  ({int status, String body}) _newTokens(Map<String, String> form) {
    if (form['client_id'] == null ||
        form['token_type'] != 'jwt' ||
        form['asymmetric_jwt'] != 'true') {
      return (status: 400, body: '{"error": "unsupported_grant_type"}');
    }
    final accepted = form['grant_type'] == 'password'
        ? {'tashi', 'tashi@example.org'}.contains(form['username']) &&
              form['password'] == 'correct horse'
        : form['refresh_token'] == _refreshToken && !forgetsLearner;
    if (!accepted) return (status: 400, body: '{"error": "invalid_grant"}');
    _token++;
    forgetsLearner = false;
    final claims = {
      'preferred_username': 'tashi',
      'name': 'Tashi Dolma བཀྲ་ཤིས།',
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
