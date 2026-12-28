import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import 'provider_account.dart';
import 'sign_up_form.dart';

/// Why the server didn't do what a visitor asked.
enum AccountProblem implements Exception { tooManyTries, offline, other }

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

  /// What the server wants to know from someone new. Throws [AccountProblem].
  Future<List<SignUpField>> signUpForm() async {
    final answer = await _send('GET', '/user_api/v1/account/registration/');
    final fields = SignUpField.listFromJson(answer.json);
    if (answer.status != 200 || fields == null) throw AccountProblem.other;
    return fields;
  }

  /// Makes an account for someone who signs in with [account], or else with the
  /// password among the [answers].
  ///
  /// Throws [AnswersRefused], [ProviderAccountRefused] or [AccountProblem] if
  /// there is no new account.
  Future<void> createAccount(
    Map<String, String> answers, {
    ProviderAccount? account,
  }) async {
    final answer = await _send('POST', '/api/user/v1/account/registration/', {
      ...answers,
      'provider': ?account?.provider.serverName,
      'access_token': ?account?.token,
    });
    final json = answer.json;
    if (json is Map) {
      if (answer.status == 200 && json['success'] == true) return;
      if (json['error_code'] == 'forbidden-request') {
        throw AccountProblem.tooManyTries;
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
    throw AccountProblem.other;
  }

  /// Asks for an email with a link to choose a new password.
  ///
  /// The server never says whether anyone has this address. Throws an
  /// [AccountProblem] if it couldn't be asked.
  Future<void> requestPasswordReset(String email) async {
    final answer = await _send('POST', '/password_reset/', {'email': email});
    final json = answer.json;
    if (answer.status == 403) throw AccountProblem.tooManyTries;
    if (answer.status != 200 || json is! Map || json['success'] != true) {
      throw AccountProblem.other;
    }
  }

  Future<ServerAnswer> _send(
    String method,
    String path, [
    Map<String, String>? form,
  ]) async {
    try {
      return await _server.sendAsVisitor(method, path, form: form);
    } on ServerFailure catch (failure) {
      throw failure == ServerFailure.offline
          ? AccountProblem.offline
          : AccountProblem.other;
    }
  }
}
