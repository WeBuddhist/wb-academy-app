import '../core/problem.dart';

/// What would happen to the learner's answers if they left the lesson now. The
/// script in its page uses the same names.
enum LearnerAnswers {
  /// The server has them, or there are none.
  safe,

  /// They are on their way to the server.
  sending,

  /// They would be lost.
  unsent,
}

/// What the page of a lesson tells the app.
class LessonEvents {
  const LessonEvents({
    required this.onComplete,
    required this.onAnswers,
    required this.onFailure,
  });

  /// Called with the id of each block that the learner completes on the page. It
  /// can still come shortly after they left.
  final void Function(String block) onComplete;

  /// Called when this changes for the answers on the page.
  final void Function(LearnerAnswers answers) onAnswers;

  /// Called when the server didn't take something that the learner sent, and the
  /// page doesn't say so. It is still on the page.
  final void Function(Problem problem) onFailure;
}
