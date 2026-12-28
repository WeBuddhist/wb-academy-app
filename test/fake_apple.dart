import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sign_in_with_apple_platform_interface/sign_in_with_apple_platform_interface.dart';

/// A stand-in for Apple's part of an iPhone, which tests don't have.
class FakeApple extends SignInWithApplePlatform {
  /// Replaces it until the test ends.
  FakeApple.install() {
    final before = SignInWithApplePlatform.instance;
    SignInWithApplePlatform.instance = this;
    addTearDown(() => SignInWithApplePlatform.instance = before);
  }

  /// The account the learner agrees to use. Without one, they close Apple's
  /// window.
  ({String email, String givenName, String familyName})? picks;

  /// What goes wrong instead, if anything.
  SignInWithAppleException? failure;

  /// Whether the learner used their account in this app before. Apple then no
  /// longer tells their name.
  bool knowsApp = false;

  /// The proof Apple gives. It is written like the real one.
  String get token {
    final claims = {'aud': 'org.webuddhist.academy', 'email': picks?.email};
    final payload = base64Url
        .encode(utf8.encode(jsonEncode(claims)))
        .replaceAll('=', '');
    return 'header.$payload.signature';
  }

  @override
  Future<AuthorizationCredentialAppleID> getAppleIDCredential({
    required List<AppleIDAuthorizationScopes> scopes,
    WebAuthenticationOptions? webAuthenticationOptions,
    String? nonce,
    String? state,
  }) async {
    if (failure case final failure?) throw failure;
    final account = picks;
    if (account == null) {
      throw const SignInWithAppleAuthorizationException(
        code: AuthorizationErrorCode.canceled,
        message: 'The operation could not be completed',
      );
    }
    String? tell(AppleIDAuthorizationScopes scope, String detail) =>
        !knowsApp && scopes.contains(scope) ? detail : null;
    final credential = AuthorizationCredentialAppleID(
      userIdentifier: account.email,
      givenName: tell(AppleIDAuthorizationScopes.fullName, account.givenName),
      familyName: tell(AppleIDAuthorizationScopes.fullName, account.familyName),
      email: tell(AppleIDAuthorizationScopes.email, account.email),
      authorizationCode: 'code',
      identityToken: token,
      state: state,
    );
    knowsApp = true;
    return credential;
  }
}
