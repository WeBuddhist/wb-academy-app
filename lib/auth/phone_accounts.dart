import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../core/server/jwt.dart';
import '../core/settings/app_settings.dart';
import 'auth_repository.dart';
import 'provider_account.dart';

/// The accounts someone has on their phone that they can use here.
class PhoneAccounts {
  PhoneAccounts(this._settings);

  final AppSettings _settings;

  /// Whose accounts this version of the app can ask for on this phone.
  late final List<AccountProvider> providers = switch (defaultTargetPlatform) {
    TargetPlatform.iOS => [
      if (_settings.offersApple) AccountProvider.apple,
      if (_settings.googleIPhoneId != null) AccountProvider.google,
    ],
    _ => [if (_settings.googleServerId != null) AccountProvider.google],
  };

  /// Google wants to be told about the app once.
  late final Future<void> _googleReady = GoogleSignIn.instance.initialize(
    clientId: _settings.googleIPhoneId,
    // An iPhone doesn't need it, and Google refuses it there if the two IDs are
    // from different projects.
    serverClientId: defaultTargetPlatform == TargetPlatform.iOS
        ? null
        : _settings.googleServerId,
  );

  /// The names Apple told, by its own ID for the learner. It only tells a name
  /// the first time, and they may still go back before they have an account.
  final _appleNames = <String?, String>{};

  /// Lets the learner pick an account in the provider's own window. Returns null
  /// if they close it, and throws a [SignInProblem] if it doesn't work.
  ///
  /// Google may open a second window, to ask for permission. On Android, closing
  /// that one looks the same as a failure.
  Future<ProviderAccount?> ask(AccountProvider provider) async {
    try {
      return await switch (provider) {
        AccountProvider.google => _askGoogle(),
        AccountProvider.apple => _askApple(),
      };
    } on GoogleSignInException catch (failure) {
      if (failure.code == GoogleSignInExceptionCode.canceled) return null;
      throw SignInProblem.other;
    } on SignInWithAppleAuthorizationException catch (failure) {
      if (failure.code == AuthorizationErrorCode.canceled) return null;
      throw SignInProblem.other;
    } on SignInWithAppleException {
      throw SignInProblem.other;
    } on PlatformException {
      throw SignInProblem.other;
    }
  }

  Future<ProviderAccount> _askGoogle() async {
    await _googleReady;
    final account = await GoogleSignIn.instance.authenticate();
    String? token;
    try {
      final permissions = account.authorizationClient;
      const wanted = ['email', 'profile'];
      // The first only works if the learner agreed before, and the second would
      // ask them again.
      final permission =
          await permissions.authorizationForScopes(wanted) ??
          await permissions.authorizeScopes(wanted);
      token = permission.accessToken;
      return ProviderAccount(
        provider: AccountProvider.google,
        token: token,
        name: account.displayName ?? '',
        email: account.email,
      );
    } finally {
      await _forgetGoogle(token);
    }
  }

  /// Leaves nothing of Google on the phone: the learner signs in to our server,
  /// not to Google. The [token] still works, but next time Google gives a new
  /// one.
  Future<void> _forgetGoogle(String? token) async {
    final google = GoogleSignIn.instance;
    try {
      await Future.wait([
        if (token != null)
          google.authorizationClient.clearAuthorizationToken(
            accessToken: token,
          ),
        google.signOut(),
      ]);
    } on PlatformException {
      // The learner can sign in all the same.
    }
  }

  Future<ProviderAccount> _askApple() async {
    final account = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.fullName,
        AppleIDAuthorizationScopes.email,
      ],
    );
    final token = account.identityToken;
    if (token == null) throw SignInProblem.other;
    final name = [?account.givenName, ?account.familyName].join(' ');
    if (name.isNotEmpty) _appleNames[account.userIdentifier] = name;
    return ProviderAccount(
      provider: AccountProvider.apple,
      token: token,
      name: _appleNames[account.userIdentifier] ?? '',
      email: switch (jwtClaims(token)) {
        {'email': final String email} => email,
        _ => '',
      },
    );
  }
}
