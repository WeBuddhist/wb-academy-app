import 'dart:convert';

/// Proof that a learner signed in. [access] goes with every request until it
/// expires, and [refresh] is then exchanged for a new pair.
class SignInTokens {
  const SignInTokens._(this.access, this.refresh, this.username, this.name);

  /// Returns null if [json] doesn't hold tokens this app can use.
  static SignInTokens? fromJson(Object? json) {
    if (json case {
      'access_token': final String access,
      'refresh_token': final String refresh,
    }) {
      if (_claims(access)
          case {'preferred_username': final String username} && final claims) {
        final name = claims['name'];
        return SignInTokens._(
          access,
          refresh,
          username,
          name is String && name.trim().isNotEmpty ? name : username,
        );
      }
    }
    return null;
  }

  /// What the server wrote about the learner inside the access token.
  static Object? _claims(String access) {
    try {
      final payload = base64Url.normalize(access.split('.')[1]);
      return jsonDecode(utf8.decode(base64Url.decode(payload)));
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    }
  }

  final String access;
  final String refresh;
  final String username;

  /// The learner's full name, or their username if they gave none.
  final String name;

  Map<String, String> toJson() => {
    'access_token': access,
    'refresh_token': refresh,
  };
}
