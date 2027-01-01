import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/ask.dart';
import '../core/parts/buttons.dart';
import '../core/parts/filled_page.dart';
import '../core/parts/next_page.dart';
import '../core/problem.dart';
import '../core/replace_screen.dart';
import '../core/theme.dart';
import '../course/content_groups.dart';
import '../course/contents.dart';
import '../course/course_cubit.dart';
import '../course/subsection_screen.dart';
import '../l10n/texts.dart';
import 'lesson_events.dart';
import 'lesson_place.dart';
import 'lesson_view.dart';

/// One lesson at a time, and the way to the one before and the next.
class LessonScreen extends StatefulWidget {
  const LessonScreen._(this.first, {required this.from});

  /// Opens the lesson at [first]. [cubit] is that of the course, which stays
  /// open below this page.
  static Route<void> route(
    CourseCubit cubit,
    Place first, {
    required String from,
  }) => MaterialPageRoute(
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: LessonScreen._(first, from: from),
    ),
  );

  final Place first;

  /// The name of the page before.
  final String from;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

/// What the learner can do at the end of a subsection.
enum _AfterEnd { nextSubsection, backToOutline }

class _LessonScreenState extends State<LessonScreen> {
  /// The block that the learner opened or went on to. Its lesson shows.
  late String _blockId = widget.first.blockId;

  /// Whether they went on from the lesson that they opened.
  bool _hasMoved = false;

  /// How long the app waits for an answer that is on its way, before it asks
  /// whether the learner would rather leave without it.
  static const _patience = Duration(seconds: 10);

  LearnerAnswers _answers = LearnerAnswers.safe;

  /// Done when an answer that the learner waits for has arrived, or with false
  /// when it got lost.
  Completer<bool>? _arrival;

  /// Whether the learner wants to go on, and the app waits for the server first.
  bool _isWaiting = false;

  @override
  void dispose() {
    _endWaiting(hasArrived: false);
    super.dispose();
  }

  void _show(Lesson lesson) {
    setState(() {
      _blockId = lesson.id;
      _hasMoved = true;
      _answers = LearnerAnswers.safe;
    });
    announce(context, _inWords(lesson));
  }

  /// Does [leave], unless the learner would rather stay and submit their answer.
  Future<void> _tryToLeave(VoidCallback leave) async {
    if (await _mayLeave() && mounted) leave();
  }

  /// Asks the learner, if there is something to lose.
  Future<bool> _mayLeave() async {
    if (!await _answersArrive() || !mounted) return false;
    if (_answers == LearnerAnswers.safe) return true;
    final texts = Texts.of(context);
    return ask(
      context,
      title: texts.courseCoursewareLeaveTitle,
      question: texts.profileUnsavedDataAlertText,
      yes: texts.coreAlertLeave,
      no: texts.courseCoursewareStay,
    );
  }

  /// Waits for an answer that is on its way to the server, but not for ever.
  /// Answers false if the app said that it got lost. It is still on the page then.
  Future<bool> _answersArrive() async {
    if (_answers != LearnerAnswers.sending) return true;
    // The learner asked for this already.
    if (_arrival != null) return false;
    final arrival = _arrival = Completer();
    setState(() => _isWaiting = true);
    final hasArrived = await arrival.future.timeout(
      _patience,
      onTimeout: () => true,
    );
    _arrival = null;
    if (mounted) setState(() => _isWaiting = false);
    return hasArrived;
  }

  void _endWaiting({required bool hasArrived}) {
    if (_arrival case final arrival? when !arrival.isCompleted) {
      arrival.complete(hasArrived);
    }
  }

  void _hearAnswers(LearnerAnswers answers) {
    if (!mounted || answers == _answers) return;
    setState(() => _answers = answers);
    if (answers != LearnerAnswers.sending) _endWaiting(hasArrived: true);
  }

  void _hearFailure(Problem problem) {
    if (!mounted) return;
    _endWaiting(hasArrived: false);
    unawaited(tell(context, problem.explain(Texts.of(context))));
  }

  /// Which lesson it is, for a screen reader.
  String _inWords(Lesson lesson) => [
    lesson.unit.name,
    if (lesson.count > 1) ...[
      lesson.name,
      Texts.of(context)
          .courseCoursewareLessonPosition(lesson.number, lesson.count),
    ],
  ].join(', ');

  /// The learner completed the block called [id]. They may have gone on to
  /// another lesson since, or out of all of them.
  void _complete(CourseCubit cubit, String id) {
    final before = _isDone(cubit);
    cubit.complete(id);
    if (mounted && !before && _isDone(cubit)) {
      announce(
        context,
        Texts.of(context).courseCourseContainerProgressCompleted,
      );
    }
  }

  /// Whether the learner completed the lesson that shows.
  bool _isDone(CourseCubit cubit) {
    final standing = cubit.state.answer;
    if (standing == null) return false;
    final place = LessonPlace.find(standing.contents, _blockId);
    return place != null && standing.isLessonDone(place.lesson);
  }

  Future<void> _finish() async {
    // What they submitted last can complete the subsection.
    if (!await _answersArrive() || !mounted) return;
    final texts = Texts.of(context);
    final standing = context.read<CourseCubit>().state.answer!;
    final place = LessonPlace.find(standing.contents, _blockId);
    if (place == null) return;
    final LessonPlace(:subsection, :nextSubsection) = place;
    final isDone = standing.isSubsectionDone(subsection);
    final answer = await offer(
      context,
      title: isDone ? texts.courseCoursewareGoodWork : null,
      message: isDone
          ? texts.coreCoursewareSectionCompleted(subsection.name)
          : texts.courseCoursewareSubsectionReached(subsection.name),
      answers: {
        if (nextSubsection != null)
          _AfterEnd.nextSubsection: texts.coreCoursewareNextSection,
        _AfterEnd.backToOutline: texts.courseCoursewareBackToOutline,
      },
    );
    if (!mounted) return;
    switch (answer) {
      case _AfterEnd.nextSubsection:
        await _goTo(nextSubsection!.id);
      case _AfterEnd.backToOutline:
        await _tryToLeave(() => Navigator.pop(context));
      case null:
    }
  }

  /// Opens the subsection called [id] or, if it is locked, the page that says
  /// why.
  Future<void> _goTo(String id) async {
    final cubit = context.read<CourseCubit>();
    Contents contents() => cubit.state.answer!.contents;
    if (contents().isLocked(id)) {
      setState(() => _isWaiting = true);
      await cubit.findOutIfOpen(id);
      if (!mounted) return;
      setState(() => _isWaiting = false);
    }
    // The page was still there meanwhile, so they can have given an answer.
    await _tryToLeave(() {
      final subsection = contents().subsection(id)?.subsection;
      if (subsection == null) return;
      if (subsection.lessons.firstOrNull case final lesson?
          when !subsection.isLocked) {
        _show(lesson);
      } else {
        replaceScreen(
          context,
          SubsectionScreen.route(cubit, id, from: widget.from),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CourseCubit>();
    final contents = cubit.state.answer?.contents;
    final place = contents == null
        ? null
        : LessonPlace.find(contents, _blockId);
    if (place == null) {
      return NextPage(
        from: widget.from,
        title: widget.first.unit.name,
        slivers: (sides) => [
          NothingListed(
            Texts.of(context).courseErrorCoursewareUnavailable,
            sides: sides,
          ),
        ],
      );
    }
    final lesson = place.lesson;
    final page = FilledPage(
      from: widget.from,
      title: lesson.unit.name,
      isTitleLive: _hasMoved,
      mark: AnimatedSwitcher(
        duration: motion(context, gentle),
        // With nothing in it, it would take the whole bar from the name.
        child: _isDone(cubit)
            ? const _CompletedMark()
            : const SizedBox.shrink(),
      ),
      top: lesson.count > 1
          ? LiveRegion(isLive: _hasMoved, child: _Position(lesson))
          : null,
      body: switch (lesson.page) {
        final page? => LessonView(
          page,
          key: ValueKey(lesson.id),
          browserPage: lesson.browserPage,
          events: LessonEvents(
            onComplete: (id) => _complete(cubit, id),
            onAnswers: _hearAnswers,
            onFailure: _hearFailure,
          ),
        ),
        null => _NotShown(lesson),
      },
      bottom: _Buttons(
        isWaiting: _isWaiting,
        onPrevious: switch (place.previous) {
          final previous? => () => _tryToLeave(() => _show(previous)),
          null => null,
        },
        onNext: switch (place.next) {
          final next? => () => _tryToLeave(() => _show(next)),
          null => null,
        },
        onFinish: _finish,
      ),
    );
    return PopScope(
      canPop: _answers == LearnerAnswers.safe,
      onPopInvokedWithResult: (hasLeft, _) {
        if (!hasLeft) _tryToLeave(() => Navigator.pop(context));
      },
      child: page,
    );
  }
}

/// Says that the learner completed the lesson.
class _CompletedMark extends StatelessWidget {
  const _CompletedMark();

  @override
  Widget build(BuildContext context) => LiveRegion(
    child: Icon(
      AppIcon.done.of(context),
      color: Theme.of(context).colorScheme.secondary,
      semanticLabel: Texts.of(context).courseCourseContainerProgressCompleted,
    ),
  );
}

/// Which lesson of its unit this is.
class _Position extends StatelessWidget {
  const _Position(this.lesson);

  /// With more lessons than this, a dash for each would be too short to see.
  static const _mostDashes = 20;

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final Lesson(:name, :number, :count) = lesson;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            spacing: 12,
            children: [
              if (count <= _mostDashes)
                Expanded(
                  child: Row(
                    spacing: 4,
                    children: [
                      for (var it = 1; it <= count; it++)
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              color: it == number
                                  ? colors.secondary
                                  : colors.outlineVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Text(
                Texts.of(context).courseCoursewareLessonPosition(number, count),
                style: textTheme.bodyMedium!.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Text(name, style: textTheme.titleSmall!.forNames),
        ],
      ),
    );
  }
}

/// Stands in for a lesson that the app can't show.
class _NotShown extends StatelessWidget {
  const _NotShown(this.lesson);

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 12,
          children: [
            Text(
              texts.courseNotAvaliableTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            Text(
              texts.courseNotAvaliableDescription,
              textAlign: TextAlign.center,
            ),
            if (lesson.browserPage case final page?) OpenInBrowser(page),
          ],
        ),
      ),
    );
  }
}

/// The way to the lesson before and the next.
class _Buttons extends StatelessWidget {
  const _Buttons({
    required this.isWaiting,
    required this.onPrevious,
    required this.onNext,
    required this.onFinish,
  });

  /// Whether the app waits for the server before it goes on. Nothing can be
  /// pressed then.
  final bool isWaiting;

  /// Null at the beginning of the course.
  final VoidCallback? onPrevious;

  /// Null at the end of a subsection.
  final VoidCallback? onNext;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 12,
        children: [
          if (onPrevious case final onPrevious?)
            Expanded(
              child: OtherButton(
                onPressed: isWaiting ? null : onPrevious,
                child: Text(texts.courseCoursewarePrevious),
              ),
            ),
          Expanded(
            child: MainButton(
              onPressed: onNext ?? onFinish,
              busy: isWaiting,
              child: Text(
                onNext == null
                    ? texts.courseCoursewareFinish
                    : texts.courseCoursewareNext,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
