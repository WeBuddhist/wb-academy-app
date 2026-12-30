import '../core/course.dart';
import '../core/server/read_json.dart';
import 'progress.dart';

/// A course with what the All Courses page has to know besides: whether the learner
/// has a certificate for it, and how far they are.
class JoinedCourse {
  const JoinedCourse(
    this.course, {
    required this.hasCertificate,
    required this.progress,
  });

  /// Returns null if [json] isn't a course that the app can show. [server] is
  /// where it comes from.
  static JoinedCourse? fromJson(Object? json, {required Uri server}) {
    if (json is! Map) return null;
    final course = Course.fromJson(json['course'], server: server);
    if (course == null) return null;
    final certificate = json['certificate'];
    return JoinedCourse(
      course,
      hasCertificate:
          certificate is Map && textFrom(certificate['url']) != null,
      progress: Progress.fromJson(json['course_progress']),
    );
  }

  final Course course;
  final bool hasCertificate;

  /// Null if the course has no assignments, or while the app doesn't know.
  final Progress? progress;

  JoinedCourse withProgress(Progress? progress) =>
      JoinedCourse(course, hasCertificate: hasCertificate, progress: progress);
}

/// Which of the courses to show. One that is still to begin is only among [all],
/// unless the learner has a certificate for it already.
enum CourseFilter {
  all,
  inProgress,

  /// With a certificate, whether or not the course has ended.
  completed,

  /// Without one.
  ended;

  /// Whether [joined] is one of them at [now].
  bool includes(JoinedCourse joined, DateTime now) {
    final JoinedCourse(:course, :hasCertificate) = joined;
    return switch (this) {
      all => true,
      completed => hasCertificate,
      ended => !hasCertificate && course.hasEndedAt(now),
      inProgress =>
        !hasCertificate && course.hasStartedAt(now) && !course.hasEndedAt(now),
    };
  }
}
