import '../core/problem.dart';
import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import '../core/server/sign_in_tokens.dart';
import '../l10n/texts.dart';
import 'provider_account.dart';

class Learner {
  const Learner({required this.username, required this.name});

  final String username;
  final String name;
}

/// Why the server doesn't let someone sign in.
enum SignInProblem implements Problem {
  wrongPassword,

  /// Staff switched the learner's account off.
  disabled,

  /// The server refuses this app, whoever the learner is.
  appRefused,
  tooManyTries;

  @override
  String explain(Texts texts) => switch (this) {
    wrongPassword => texts.coreErrorInvalidCredentials,
    disabled => texts.authorizationErrorDisabledAccount,
    appRefused => texts.authorizationSignInAppRefused,
    tooManyTries => texts.authorizationSignInTooManyTries,
  };
}

class AuthRepository {
  AuthRepository(this._server);

  final ServerClient _server;

  /// Tells when the learner's sign-in has ended without them logging out.
  Stream<void> get signInEnded => _server.signInEnded;

  /// Who was signed in when the app was last open, if anyone.
  Future<Learner?> restore() async {
    final tokens = await _server.restore();
    return tokens == null ? null : _learner(tokens);
  }

  /// Throws a [Problem] if it doesn't work.
  Future<Learner> signIn(String username, String password) async =>
      await _known(
        _server.signIn({
          'grant_type': 'password',
          'username': username,
          'password': password,
        }),
      ) ??
      (throw SignInProblem.wrongPassword);

  /// Returns null if nobody here has this [account] yet. The server says the
  /// same when it can't check the account.
  ///
  /// Throws a [Problem] if it doesn't work.
  Future<Learner?> signInWith(ProviderAccount account) => _known(
    _server.signIn({
      'access_token': account.token,
    }, path: '/oauth2/exchange_access_token/${account.provider.serverName}/'),
  );

  /// Who is [signingIn], or null if the server doesn't know them.
  Future<Learner?> _known(Future<SignInTokens> signingIn) async {
    try {
      return _learner(await signingIn);
    } on TokensRefused catch (refusal) {
      if (refusal.isAboutLearner) return null;
      throw switch (refusal) {
        TokensRefused(reason: 'account_disabled') => SignInProblem.disabled,
        TokensRefused(status: 400 || 401) => SignInProblem.appRefused,
        TokensRefused(status: 429) => SignInProblem.tooManyTries,
        _ => ServerFailure.other,
      };
    }
  }

  void cancelSignIn() => _server.cancelSignIn();

  Future<void> signOut() => _server.signOut();

  /// Tells the server the learner is here, which it keeps as their last visit.
  /// This is also how the app finds out that a sign-in has ended.
  Future<void> recordVisit() async {
    try {
      await _server.get('/api/mobile/v1/my_user_info');
    } on ServerFailure {
      // The learner didn't ask for this, so there is nothing to tell them.
    }
  }

  static Learner _learner(SignInTokens tokens) =>
      Learner(username: tokens.username, name: tokens.name);
}
