import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import '../core/server/sign_in_tokens.dart';

class Learner {
  const Learner({required this.name});

  final String name;
}

/// Why signing in didn't work.
enum SignInProblem implements Exception {
  wrongPassword,

  /// The server refuses this app, whoever the learner is.
  appRefused,
  tooManyTries,
  offline,
  other,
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

  /// Throws a [SignInProblem] if it doesn't work.
  Future<Learner> signIn(String username, String password) async {
    try {
      return _learner(
        await _server.signIn({
          'grant_type': 'password',
          'username': username,
          'password': password,
        }),
      );
    } on TokensRefused catch (refusal) {
      throw switch (refusal) {
        TokensRefused(isAboutLearner: true) => SignInProblem.wrongPassword,
        TokensRefused(status: 400 || 401) => SignInProblem.appRefused,
        TokensRefused(status: 429) => SignInProblem.tooManyTries,
        _ => SignInProblem.other,
      };
    } on ServerFailure catch (failure) {
      throw failure == ServerFailure.offline
          ? SignInProblem.offline
          : SignInProblem.other;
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

  static Learner _learner(SignInTokens tokens) => Learner(name: tokens.name);
}
