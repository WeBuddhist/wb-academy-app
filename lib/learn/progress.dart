/// How many of the assignments of a course the learner completed.
class Progress {
  const Progress({required this.done, required this.total});

  /// Returns null if [json] doesn't say, or if the course has no assignments.
  static Progress? fromJson(Object? json) => switch (json) {
    {
      'assignments_completed': final int done,
      'total_assignments_count': final int total,
    }
        when total > 0 =>
      Progress(done: done, total: total),
    _ => null,
  };

  final int done;

  /// More than zero.
  final int total;

  /// From 0 to 1.
  double get part => done / total;
}
