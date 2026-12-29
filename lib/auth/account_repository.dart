import '../core/problem.dart';
import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import '../l10n/texts.dart';
import 'provider_account.dart';
import 'sign_up_form.dart';

/// The server wants a visitor to wait.
enum TooManyTries implements Problem {
  /// It takes no more new accounts from this internet connection.
  toSignUp,

  /// It sends no more emails to choose a new password.
  toResetPassword;

  @override
  String explain(Texts texts) => switch (this) {
    toSignUp => texts.authorizationSignUpTooManyTries,
    toResetPassword => texts.authorizationForgotTooManyTries,
  };
}

/// The server can't use these answers, for the reason beside each.
class AnswersRefused implements Exception {
  const AnswersRefused(this.reasons);

  final Map<String, Refused> reasons;
}

/// The server can't check the account that someone wanted to sign up with.
class ProviderAccountRefused implements Exception {
  const ProviderAccountRefused();
}

/// Makes accounts, and helps learners back into theirs.
class AccountRepository {
  AccountRepository(this._server);

  final ServerClient _server;

  /// What the server wants to know from someone new. Throws a [Problem].
  Future<List<SignUpField>> signUpForm() async {
    final answer = await _server.sendAsVisitor(
      'GET',
      '/user_api/v1/account/registration/',
    );
    final fields = SignUpField.listFromJson(answer.json);
    if (answer.status != 200 || fields == null) throw ServerFailure.other;
    return fields;
  }

  /// Makes an account for someone who signs in with [account], or else with the
  /// password among the [answers].
  ///
  /// Throws [AnswersRefused], [ProviderAccountRefused] or a [Problem] if there
  /// is no new account.
  Future<void> createAccount(
    Map<String, String> answers, {
    ProviderAccount? account,
  }) async {
    final answer = await _server.sendAsVisitor(
      'POST',
      '/api/user/v1/account/registration/',
      form: {
        ...answers,
        'provider': ?account?.provider.serverName,
        'access_token': ?account?.token,
      },
    );
    final json = answer.json;
    if (json is Map) {
      if (answer.status == 200 && json['success'] == true) return;
      if (json['error_code'] == 'forbidden-request') {
        throw TooManyTries.toSignUp;
      }
      final reasons = {
        for (final MapEntry(:key, :value) in json.entries)
          if (value case [{'user_message': final String reason}, ...])
            '$key': Refused(reason),
      };
      if (reasons.containsKey('access_token')) {
        throw const ProviderAccountRefused();
      }
      if (reasons.isNotEmpty) throw AnswersRefused(reasons);
    }
    throw ServerFailure.other;
  }

  /// Asks for an email with a link to choose a new password.
  ///
  /// The server never says whether anyone has this address. Throws a [Problem]
  /// if it couldn't be asked.
  Future<void> requestPasswordReset(String email) async {
    final answer = await _server.sendAsVisitor(
      'POST',
      '/password_reset/',
      form: {'email': email},
    );
    final json = answer.json;
    if (answer.status == 403) throw TooManyTries.toResetPassword;
    if (answer.status != 200 || json is! Map || json['success'] != true) {
      throw ServerFailure.other;
    }
  }
}
