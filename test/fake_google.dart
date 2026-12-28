import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

/// A stand-in for Google's part of the phone, which tests don't have.
class FakeGoogle extends GoogleSignInPlatform {
  /// Replaces it until the test ends.
  FakeGoogle.install() {
    // Without this one, the app can't reach the phone's own.
    GoogleSignInPlatform.instance = this;
    addTearDown(() => GoogleSignInPlatform.instance = FakeGoogle._());
  }

  FakeGoogle._();

  /// The account the learner picks. Without one, they close Google's window.
  ({String email, String? name})? picks;

  /// What goes wrong instead, if anything.
  Object? failure;

  /// Whether Google asks the learner before it gives a token.
  bool asksFirst = false;

  /// Whether the learner then says no.
  bool isRefused = false;

  /// Whether the phone fails to forget what Google keeps on it.
  bool forgetsBadly = false;

  /// What the app says about itself.
  InitParameters? app;

  /// What Google still keeps on the phone.
  final kept = <String>{};

  @override
  Future<void> init(InitParameters params) async => app = params;

  @override
  bool supportsAuthenticate() => true;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters _) async {
    if (app == null) throw StateError('Google does not know the app yet');
    if (failure case final failure?) throw failure;
    final account = picks;
    if (account == null) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    kept.add('account');
    return AuthenticationResults(
      user: GoogleSignInUserData(
        email: account.email,
        id: account.email,
        displayName: account.name,
      ),
      authenticationTokens: const AuthenticationTokenData(idToken: 'id-token'),
    );
  }

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    if (asksFirst && !params.request.promptIfUnauthorized) return null;
    if (asksFirst && isRefused) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    kept.add('token');
    return const ClientAuthorizationTokenData(accessToken: 'google-token');
  }

  @override
  Future<void> clearAuthorizationToken(ClearAuthorizationTokenParams _) async {
    if (forgetsBadly) throw PlatformException(code: 'Clear Failed');
    kept.remove('token');
  }

  @override
  Future<void> signOut(SignOutParams _) async {
    if (forgetsBadly) throw PlatformException(code: 'Clear Failed');
    kept.remove('account');
  }

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters _,
  ) => null;

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters _,
  ) => throw UnimplementedError();

  @override
  Future<void> disconnect(DisconnectParams _) => throw UnimplementedError();
}
