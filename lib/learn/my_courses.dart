/// A course the learner joined.
class Course {
  const Course({
    required this.id,
    required this.name,
    required this.picture,
    required this.starts,
    required this.startsInWords,
    required this.ends,
  });

  /// Returns null if [json] isn't a course that the app can show. [server] is
  /// where it comes from.
  static Course? fromJson(Object? json, {required Uri server}) {
    if (json case {'id': final String id, 'name': final String name}) {
      final picture = _text(json['course_image']);
      return Course(
        id: id,
        name: name.trim(),
        picture: picture == null || Uri.tryParse(picture) == null
            ? null
            : server.resolve(picture),
        // Without a start, the server still sends one, far in the future.
        starts: json['start_type'] == 'empty' ? null : _date(json['start']),
        startsInWords: json['start_type'] == 'string'
            ? _text(json['start_display'])
            : null,
        ends: _date(json['end']),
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
}

/// Something the learner has to hand in, and hasn't yet.
class Assignment {
  const Assignment({required this.name, required this.due});

  final String name;
  final DateTime due;
}

/// The course the learner did something in last, or joined last.
class CurrentCourse {
  const CurrentCourse({
    required this.course,
    required this.done,
    required this.total,
    required this.started,
    required this.lastUnit,
    required this._assignments,
  });

  static CurrentCourse? fromJson(Object? json, {required Uri server}) {
    if (json is! Map) return null;
    final course = Course.fromJson(json['course'], server: server);
    if (course == null) return null;
    final status = json['course_status'];
    final (done, total) = switch (json['course_progress']) {
      {
        'assignments_completed': final int done,
        'total_assignments_count': final int total,
      } =>
        (done, total),
      _ => (0, 0),
    };
    return CurrentCourse(
      course: course,
      done: done,
      total: total,
      started: status is Map,
      lastUnit: status is Map
          ? _text(status['last_visited_unit_display_name'])
          : null,
      assignments: _unfinished(json['course_assignments']),
    );
  }

  final Course course;

  /// How many of the [total] assignments the learner completed.
  final int done;
  final int total;

  final bool started;

  /// The name of the unit where the learner completed something last.
  final String? lastUnit;

  final List<Assignment> _assignments;

  /// The assignments that are late at [now].
  List<Assignment> lateAt(DateTime now) => [
    for (final assignment in _assignments)
      if (assignment.due.isBefore(now)) assignment,
  ];

  /// The assignments due after [now], on the first day that has any.
  ///
  /// The server names no later ones, but by its own clock. For the learner, some
  /// of them can be due the day after.
  List<Assignment> nextAt(DateTime now) {
    final coming = [
      for (final assignment in _assignments)
        if (!assignment.due.isBefore(now)) assignment,
    ];
    return [
      for (final assignment in coming)
        if (_day(assignment.due) == _day(coming.first.due)) assignment,
    ];
  }

  static (int, int, int) _day(DateTime date) =>
      (date.year, date.month, date.day);

  /// The server also names those that were finished in time.
  static List<Assignment> _unfinished(Object? json) => [
    if (json is Map)
      for (final list in [json['past_assignments'], json['future_assignments']])
        if (list is List)
          for (final assignment in list)
            if (assignment case {
              'title': final String name,
              'date': final String date,
              'complete': != true,
            })
              if (_date(date) case final due?)
                Assignment(name: name.trim(), due: due),
  ];
}

class MyCourses {
  const MyCourses({required this.current, required this.others});

  /// Returns null if [json] isn't the server's list of courses.
  static MyCourses? fromJson(Object? json, {required Uri server}) {
    if (json case {'enrollments': {'results': final List<Object?> joined}}) {
      return MyCourses(
        current: CurrentCourse.fromJson(json['primary'], server: server),
        others: [
          for (final one in joined)
            if (one is Map) ?Course.fromJson(one['course'], server: server),
        ],
      );
    }
    return null;
  }

  /// Null if the learner has no courses, or the app cannot read this one.
  final CurrentCourse? current;

  /// The first few of the other courses.
  final List<Course> others;

  bool get isEmpty => current == null && others.isEmpty;
}

DateTime? _date(Object? json) =>
    json is String ? DateTime.tryParse(json)?.toLocal() : null;

String? _text(Object? json) =>
    json is String && json.trim().isNotEmpty ? json.trim() : null;
