import 'dart:async';

import '../core/server/answer_cubit.dart';
import '../core/video_place.dart';
import 'course_repository.dart';
import 'course_standing.dart';
import 'late_completions.dart';
import 'results.dart';
import 'watched_videos.dart';

/// What is in a course, and how far the learner is, for its page.
class CourseCubit extends AnswerCubit<CourseStanding> {
  CourseCubit(this._repository, this._lateCompletions);

  final CourseRepository _repository;
  final LateCompletions _lateCompletions;

  /// Whether the results are still to come. They take longer than the contents.
  bool get isWaitingForResults => state.busy && state.answer?.results == null;

  /// How long the server can take to open what an answer unlocks. It works out
  /// the grade first.
  static const _timeToOpen = Duration(seconds: 10);
  static const _untilNextTry = Duration(seconds: 2);

  /// Runs while the server may still be doing that.
  Timer? _opening;

  /// The blocks that the learner completed while the course is open. What the
  /// server answers can be from before that.
  final _completed = <String>{};

  /// The same for how far they are in the videos that they began.
  final _videoPlaces = <VideoKey, VideoPlace>{};

  late final _watched = WatchedVideos(_repository.complete, complete);

  /// Whether the learner is in a lesson. The app asks for the server's numbers
  /// when they come back from it.
  bool _isInLesson = false;

  /// What [comeBack] is doing, until it is done.
  Future<void>? _comingBack;

  @override
  Future<CourseStanding?> kept() => _repository.kept();

  @override
  Stream<CourseStanding> newest() => _repository.newest().map(
    (standing) => _completed
        .fold(standing, (it, id) => it.withCompleted(id))
        .withVideoPlaces(_videoPlaces),
  );

  @override
  Future<void> comeBack() {
    late final Future<void> comingBack;
    comingBack = super.comeBack().whenComplete(() {
      if (identical(comingBack, _comingBack)) _comingBack = null;
    });
    return _comingBack = comingBack;
  }

  /// Asks again after [lesson], where the learner may complete something.
  Future<void> comeBackFromLesson(Future<void> lesson) async {
    _isInLesson = true;
    await lesson;
    _isInLesson = false;
    await comeBack();
  }

  /// Done when the app knows whether the locked [subsection] is open by now, or
  /// that it can't find out. What the learner completed can have opened it, here
  /// or on the website.
  Future<void> findOutIfOpen(String subsection) async {
    await (_comingBack ?? comeBack());
    while (_opening != null &&
        (state.answer?.contents.isLocked(subsection) ?? false)) {
      await Future<void>.delayed(_untilNextTry);
      if (isClosed) return;
      await (_comingBack ?? comeBack());
    }
  }

  /// Asks once more when the server has had the time to open something.
  void _waitForOpening() {
    _opening?.cancel();
    _opening = Timer(_timeToOpen, () {
      _opening = null;
      if (state.answer?.contents.isAnyLocked ?? false) unawaited(comeBack());
    });
  }

  /// The learner completed the block called [id], and the server knows it. The
  /// course says so at once. Only the server counts the [Results].
  ///
  /// It can come after the learner left the lesson, or the course. It comes again
  /// for each new answer, and when they open an assignment that has its grade.
  void complete(String id) {
    final isFirst = _completed.add(id);
    if (isFirst && !_isInLesson) _lateCompletions.add();
    if (isClosed) return;
    final standing = state.answer;
    if (standing == null) return;
    final contents = standing.contents;
    // A better answer can open something too.
    if (contents.isAnyLocked && (isFirst || contents.givesPoints(id))) {
      _waitForOpening();
    }
    if (!isFirst) return;
    _show(standing.withCompleted(id));
    // One of them may open now. Otherwise the server can wait until the learner
    // comes back from the lesson.
    if (contents.isAnyLocked || !_isInLesson) unawaited(comeBack());
  }

  /// The learner watched the video called [id].
  void watched(String id) {
    if (!(state.answer?.contents.isCompleted(id) ?? false)) _watched.add(id);
  }

  /// The learner stopped at [place] in the video with this [key].
  void keepVideoPlace(VideoKey key, VideoPlace place) {
    _videoPlaces[key] = place;
    unawaited(_repository.keepPlace(key, place));
    if (isClosed) return;
    if (state.answer case final standing?) {
      _show(standing.withVideoPlaces({key: place}));
    }
  }

  /// Shows what changed on the phone. The app may be asking the server still.
  void _show(CourseStanding standing) => emit(
    AnswerState(answer: standing, busy: state.busy, problem: state.problem),
  );

  @override
  Future<void> close() {
    _watched.close();
    _opening?.cancel();
    _opening = null;
    return super.close();
  }
}
