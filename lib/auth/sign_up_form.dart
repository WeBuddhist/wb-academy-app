import 'email.dart';

enum SignUpFieldKind {
  text,
  email,
  password,
  longText,
  choice,
  checkbox,

  /// Not a question: something people agree to by creating an account.
  statement,
}

/// One question of the sign-up form, as the server describes it.
class SignUpField {
  const SignUpField._({
    required this.name,
    required this.label,
    required this.help,
    required this.kind,
    required this.isRequired,
    required this.initial,
    required this.options,
    required this._minLength,
    required this._maxLength,
  });

  /// What the server calls the field.
  final String name;

  /// What the learner sees, in their language.
  final String label;
  final String help;
  final SignUpFieldKind kind;
  final bool isRequired;
  final String initial;

  /// For a [SignUpFieldKind.choice]: what each answer is called.
  final Map<String, String> options;
  final int? _minLength;
  final int? _maxLength;

  /// Reads the form, or returns null if [json] isn't one.
  static List<SignUpField>? listFromJson(Object? json) {
    if (json case {'fields': final List<Object?> fields}
        when fields.isNotEmpty) {
      final read = [for (final field in fields) ?_fromJson(field)];
      return read.isEmpty ? null : read;
    }
    return null;
  }

  static SignUpField? _fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final label = json['label'];
    if (name is! String || label is! String) return null;
    final isRequired = json['required'] == true;
    final kind = switch (json['type']) {
      'text' => SignUpFieldKind.text,
      'email' => SignUpFieldKind.email,
      'password' => SignUpFieldKind.password,
      'textarea' => SignUpFieldKind.longText,
      'select' => SignUpFieldKind.choice,
      'checkbox' => SignUpFieldKind.checkbox,
      'plaintext' => SignUpFieldKind.statement,
      _ => null,
    };
    // Without an answer to this the server refuses the learner, so ask anyway.
    if (kind == null && !isRequired) return null;
    final restrictions = json['restrictions'];
    final options = json['options'];
    final chosen = [
      if (options is List)
        for (final option in options)
          if (option case {'value': final String value, 'default': true}) value,
    ];
    final initial = json['defaultValue'];
    return SignUpField._(
      name: name,
      label: _withoutTags(label),
      help: switch (json['instructions']) {
        final String help => help,
        _ => '',
      },
      kind: kind ?? SignUpFieldKind.text,
      isRequired: isRequired,
      initial: kind == SignUpFieldKind.statement
          ? 'true'
          : initial is String && initial.isNotEmpty
          ? initial
          : chosen.firstOrNull ?? '',
      options: {
        if (options is List)
          for (final option in options)
            if (option case {
              'value': final String value,
              'name': final String name,
            })
              value: name,
      },
      minLength: _length(restrictions, 'min_length'),
      maxLength: _length(restrictions, 'max_length'),
    );
  }

  /// The server puts links and line breaks in what people agree to.
  static String _withoutTags(String label) => label
      .replaceAll(RegExp('<[^>]*>'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static int? _length(Object? restrictions, String name) {
    final length = restrictions is Map ? restrictions[name] : null;
    return length is int ? length : null;
  }

  /// What is wrong with [answer], as far as the app can tell without asking the
  /// server, which only answers a few such questions a week.
  SignUpMistake? mistakeIn(String answer) {
    if (answer.isEmpty) return isRequired ? const Missing() : null;
    final length = answer.runes.length;
    if (_minLength case final least? when length < least) {
      return TooShort(least);
    }
    if (_maxLength case final most? when length > most) return TooLong(most);
    if (kind == SignUpFieldKind.email && !looksLikeEmail(answer)) {
      return const NotAnEmail();
    }
    return null;
  }
}

/// Why an answer in the sign-up form can't be used.
sealed class SignUpMistake {
  const SignUpMistake();
}

class Missing extends SignUpMistake {
  const Missing();
}

class TooShort extends SignUpMistake {
  const TooShort(this.least);

  final int least;
}

class TooLong extends SignUpMistake {
  const TooLong(this.most);

  final int most;
}

class NotAnEmail extends SignUpMistake {
  const NotAnEmail();
}

/// The server explains it, in the learner's language.
class Refused extends SignUpMistake {
  const Refused(this.explanation);

  final String explanation;
}
