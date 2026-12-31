import 'dart:async';

/// Tells the pages with the learner's courses when a completion comes only
/// after they asked the server for its numbers.
///
/// The learner can leave a lesson, and the course, while the server is still
/// taking in what they did there.
class LateCompletions {
  final _all = StreamController<void>.broadcast();

  /// Gives something each time.
  Stream<void> get all => _all.stream;

  void add() => _all.add(null);
}
