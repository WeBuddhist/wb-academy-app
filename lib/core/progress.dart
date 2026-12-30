/// How many of the things in a course the learner completed, such as its
/// assignments or its videos.
class Progress {
  const Progress({required this.done, required this.total});

  /// How many assignments. Returns null if [json] doesn't say, or if the course has
  /// none.
  static Progress? fromJson(Object? json) => switch (json) {
    {
      'assignments_completed': final int done,
      'total_assignments_count': final int total,
    }
        when total > 0 =>
      Progress(done: done, total: total),
    _ => null,
  };

  /// How many of [all] are done. Returns null if there are none at all.
  static Progress? of<T>(List<T> all, bool Function(T) isDone) => all.isEmpty
      ? null
      : Progress(done: all.where(isDone).length, total: all.length);

  final int done;

  /// More than zero.
  final int total;

  bool get isAll => done == total;

  /// From 0 to 1.
  double get part => done / total;

  /// Rounded down: 100 only when all are done.
  int get percent => done * 100 ~/ total;
}
