import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/tab_page.dart';
import '../core/parts/wait.dart';
import '../core/problem.dart';
import '../core/server/server_connection.dart';
import '../l10n/texts.dart';
import 'course_card.dart';
import 'current_course_card.dart';
import 'learn_cubit.dart';
import 'my_courses.dart';

/// The Learn tab: the learner's courses.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  /// Asks again when the learner comes back to the app. Since they left, they may
  /// have done something on the website, and what was due tomorrow may be late.
  late final AppLifecycleListener _comesBack;

  @override
  void initState() {
    super.initState();
    _comesBack = AppLifecycleListener(
      onShow: context.read<LearnCubit>().comeBack,
    );
  }

  @override
  void dispose() {
    _comesBack.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LearnState(:courses, :busy, :problem) = context
        .watch<LearnCubit>()
        .state;
    final texts = Texts.of(context);
    return TabPage(
      title: texts.dashboardLearnTitle,
      onRefresh: context.read<LearnCubit>().refresh,
      slivers: (sides) {
        Widget part(double top, Widget child) => SliverPadding(
          padding: sides.copyWith(top: top),
          sliver: SliverToBoxAdapter(child: child),
        );
        return [
          if (problem != null) part(16, _Trouble(problem, busy: busy)),
          if (courses == null && problem == null)
            part(16, const CurrentCourseOutline()),
          if (courses != null && courses.isEmpty)
            SliverPadding(
              padding: sides,
              sliver: const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: _NoCourses()),
              ),
            ),
          if (courses?.current case final current?)
            part(
              16,
              CurrentCourseCard(current, key: ValueKey(current.course.id)),
            ),
          if (courses != null && courses.others.isNotEmpty) ...[
            part(
              32,
              Heading.ofPart(
                child: Text(
                  texts.dashboardHeaderCourses,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            SliverToBoxAdapter(child: _Others(courses.others, sides: sides)),
          ],
        ];
      },
    );
  }
}

class _NoCourses extends StatelessWidget {
  const _NoCourses();

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 56,
          backgroundColor: theme.colorScheme.secondaryContainer,
          foregroundColor: theme.colorScheme.onSurfaceVariant,
          child: Icon(AppIcon.learn.of(context), size: 56),
        ),
        const SizedBox(height: 24),
        Text(
          texts.dashboardLearnNoCoursesViewNoCourses,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(texts.dashboardEmptySubtitle, textAlign: TextAlign.center),
      ],
    );
  }
}

/// Says why the newest courses aren't here. It stays while the app tries again.
class _Trouble extends StatelessWidget {
  const _Trouble(this.problem, {required this.busy});

  final Problem problem;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final colors = Theme.of(context).colorScheme;
    final why = problem.explain(texts);
    return Appear(
      child: Card(
        // Android says only what is new to it, and the card stays the same.
        semanticContainer: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            spacing: 12,
            children: [
              Icon(
                (problem == ServerFailure.offline
                        ? AppIcon.offline
                        : AppIcon.problem)
                    .of(context),
                color: colors.error,
              ),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Said again if trying again didn't help.
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: busy ? Text(why) : AnnouncedText(why),
                    ),
                    LinkButton(
                      onPressed: busy
                          ? null
                          : context.read<LearnCubit>().refresh,
                      child: busy
                          ? const Wait()
                          : Text(texts.coreViewSnackbarTryAgainBtn),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The other courses, side by side.
class _Others extends StatelessWidget {
  const _Others(this.courses, {required this.sides});

  static const _between = 12.0;

  /// How much of the next card shows, so that the learner sees there is more.
  static const _peek = 0.35;

  final List<Course> courses;
  final EdgeInsets sides;

  /// As many cards as fit when each is at least [least] wide, and part of the
  /// next.
  static double _cardWidth(double space, double least) {
    final whole = max(
      1,
      ((space - _peek * least) / (least + _between)).floor(),
    );
    return (space - whole * _between) / (whole + _peek);
  }

  @override
  Widget build(BuildContext context) {
    final width = _cardWidth(
      MediaQuery.sizeOf(context).width - sides.left,
      MediaQuery.textScalerOf(context).scale(140),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // The space below is for the shadows.
      padding: sides.copyWith(top: 12, bottom: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _between,
          children: [
            for (final course in courses)
              SizedBox(width: width, child: CourseCard(course)),
          ],
        ),
      ),
    );
  }
}
