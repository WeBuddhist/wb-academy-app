import 'server/read_json.dart';

/// Why the learner can't open a course they joined.
sealed class Lock {
  const Lock();

  /// Returns null if the learner can open it. [json] is what the server says about
  /// that.
  static Lock? fromJson(Object? json) => switch (json) {
    {'has_access': false, 'error_code': 'course_not_started'} =>
      const NotStarted(),
    {
      'has_access': false,
      'error_code': 'audit_expired',
      'user_message': final String inWords,
    } =>
      AccessExpired(inWords),
    {'has_access': false} => const NoAccess(),
    _ => null,
  };
}

class NotStarted extends Lock {
  const NotStarted();
}

/// The learner could open it only for some time.
class AccessExpired extends Lock {
  const AccessExpired(this.inWords);

  /// What the server says about it, with the day, in the learner's language.
  final String inWords;
}

/// For a reason that the learner can do nothing with.
class NoAccess extends Lock {
  const NoAccess();
}

/// A course the learner joined.
class Course {
  const Course({
    required this.id,
    required this.name,
    required this.picture,
    required this.starts,
    required this.startsInWords,
    required this._opens,
    required this.ends,
    required this._lock,
  });

  /// Returns null if [json] isn't a course that the app can show. [server] is
  /// where it comes from.
  static Course? fromJson(Object? json, {required Uri server}) {
    if (json case {'id': final String id, 'name': final String name}) {
      final picture = textFrom(json['course_image']);
      final opens = dateFrom(json['start']);
      return Course(
        id: id,
        name: name.trim(),
        picture: picture == null || Uri.tryParse(picture) == null
            ? null
            : server.resolve(picture),
        // Without a start, the server still sends one, far in the future.
        starts: json['start_type'] == 'empty' ? null : opens,
        startsInWords: json['start_type'] == 'string'
            ? textFrom(json['start_display'])
            : null,
        opens: opens,
        ends: dateFrom(json['end']),
        lock: Lock.fromJson(json['courseware_access']),
      );
    }
    return null;
  }

  final String id;
  final String name;
  final Uri? picture;

  /// Null if staff haven't said when.
  final DateTime? starts;

  /// What staff want to say instead of the date, such as "Spring". [starts] can
  /// then be far in the future too.
  final String? startsInWords;
  final DateTime? ends;

  /// When the server lets learners in. Far in the future if staff haven't said
  /// when, unlike [starts].
  final DateTime? _opens;

  /// Why the server didn't let the learner in, when the app asked.
  final Lock? _lock;

  /// Why the learner can't open it at [now]. Null if they can. A course can have
  /// started since the server said that it hadn't.
  Lock? lockAt(DateTime now) =>
      _lock is NotStarted && _opens != null && hasStartedAt(now) ? null : _lock;

  bool hasStartedAt(DateTime now) => !(_opens?.isAfter(now) ?? false);

  bool hasEndedAt(DateTime now) => ends?.isBefore(now) ?? false;
}
