import '../core/course.dart';
import '../core/progress.dart';
import '../core/server/read_json.dart';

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
    required this.progress,
    required this.started,
    required this.lastUnit,
    required this.lastDone,
    required this._assignments,
  });

  static CurrentCourse? fromJson(Object? json, {required Uri server}) {
    if (json is! Map) return null;
    final course = Course.fromJson(json['course'], server: server);
    if (course == null) return null;
    final status = json['course_status'];
    return CurrentCourse(
      course: course,
      progress: Progress.fromJson(json['course_progress']),
      started: status is Map,
      lastUnit: status is Map
          ? textFrom(status['last_visited_unit_display_name'])
          : null,
      lastDone: status is Map
          ? textFrom(status['last_visited_block_id'])
          : null,
      assignments: _unfinished(json['course_assignments']),
    );
  }

  final Course course;

  /// Null if the course has no assignments.
  final Progress? progress;

  final bool started;

  /// The name of the unit where the learner completed something last.
  final String? lastUnit;

  /// The id of what they completed there.
  final String? lastDone;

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
              if (dateFrom(date) case final due?)
                Assignment(name: name.trim(), due: due),
  ];
}

class MyCourses {
  const MyCourses({
    required this.current,
    required this.others,
    required this.count,
  });

  /// Returns null if [json] isn't the server's list of courses.
  static MyCourses? fromJson(Object? json, {required Uri server}) {
    if (json case {
      'enrollments': {
        'results': final List<Object?> joined,
        'count': final int others,
      },
    }) {
      return MyCourses(
        current: CurrentCourse.fromJson(json['primary'], server: server),
        others: [
          for (final one in joined)
            if (one is Map) ?Course.fromJson(one['course'], server: server),
        ],
        // The server doesn't count the current one.
        count: others + (json['primary'] == null ? 0 : 1),
      );
    }
    return null;
  }

  /// Null if the learner has no courses, or the app cannot read this one.
  final CurrentCourse? current;

  /// The first few of the other courses.
  final List<Course> others;

  /// How many courses the learner has in all.
  final int count;

  bool get isEmpty => current == null && others.isEmpty;
}
