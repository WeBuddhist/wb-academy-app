import 'dart:convert';

/// What is written inside [token], or null if it isn't a JWT.
///
/// This doesn't check who wrote it. Only the server can.
Object? jwtClaims(String token) {
  try {
    final payload = base64Url.normalize(token.split('.')[1]);
    return jsonDecode(utf8.decode(base64Url.decode(payload)));
  } on FormatException {
    return null;
  } on RangeError {
    return null;
  }
}
