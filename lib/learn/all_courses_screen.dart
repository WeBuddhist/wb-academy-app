import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/course_dates.dart';
import '../core/parts/filters.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/parts/wait.dart';
import '../core/problem_or_outline.dart';
import '../course/course_screen.dart';
import '../course/late_completions.dart';
import '../l10n/texts.dart';
import 'all_courses_cubit.dart';
import 'course_card.dart';
import 'joined_course.dart';
import 'learn_repository.dart';
import 'no_courses.dart';

/// Every course that the learner joined.
class AllCoursesScreen extends StatefulWidget {
  const AllCoursesScreen({super.key});

  static Route<void> route(LearnRepository repository) => MaterialPageRoute(
    builder: (_) => BlocProvider(
      create: (context) =>
          AllCoursesCubit(repository, context.read<LateCompletions>())..open(),
      child: const AllCoursesScreen(),
    ),
  );

  @override
  State<AllCoursesScreen> createState() => _AllCoursesScreenState();
}

class _AllCoursesScreenState extends State<AllCoursesScreen> {
  var _filter = CourseFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AllCoursesCubit>().state;
    final courses = state.answer;
    final refresh = context.read<AllCoursesCubit>().refresh;
    final texts = Texts.of(context);
    final now = DateTime.now();
    final shown = [
      for (final joined in courses?.known ?? const <JoinedCourse>[])
        if (_filter.includes(joined, now)) joined,
    ];
    final missing = courses?.missing ?? 0;
    // A course that the app doesn't know yet could be one to show.
    final isUnsure = courses == null || shown.isEmpty && missing > 0;
    return NextPage(
      from: texts.dashboardLearnTitle,
      title: texts.dashboardLearnAllCourses,
      onRefresh: refresh,
      slivers: (sides) => [
        SliverToBoxAdapter(
          child: Filters(
            sides: sides,
            names: {
              for (final filter in CourseFilter.values)
                filter: _inWords(filter, texts).name,
            },
            chosen: _filter,
            onChoose: (filter) => setState(() => _filter = filter),
          ),
        ),
        ProblemOrOutline(
          state,
          isUnsure: isUnsure,
          outline: const _CardsOutline(),
          onTryAgain: refresh,
          sides: sides,
          top: 12,
        ),
        if (state.problem != null && missing > 0)
          PagePart(
            sides: sides,
            top: 12,
            child: Text(texts.dashboardLearnMissingCourses(missing)),
          ),
        if (shown.isNotEmpty)
          SliverPadding(
            padding: sides.copyWith(top: 12),
            sliver: _Cards(shown),
          ),
        if (!isUnsure && shown.isEmpty)
          NoCourses(sides: sides, message: _inWords(_filter, texts).ifNone),
      ],
    );
  }
}

/// What [filter] is called, and what to say if no course is in it.
({String name, String ifNone}) _inWords(CourseFilter filter, Texts texts) =>
    switch (filter) {
      CourseFilter.all => (
        name: texts.dashboardLearnCategoryAll,
        ifNone: texts.dashboardLearnNoCoursesViewNoCourses,
      ),
      CourseFilter.inProgress => (
        name: texts.dashboardLearnCategoryInProgress,
        ifNone: texts.dashboardLearnNoCoursesViewNoCoursesInProgress,
      ),
      CourseFilter.completed => (
        name: texts.dashboardLearnCategoryCompleted,
        ifNone: texts.dashboardLearnNoCoursesViewNoCompletedCourses,
      ),
      CourseFilter.ended => (
        name: texts.coreDateEnded,
        ifNone: texts.dashboardLearnNoCoursesViewNoCourses,
      ),
    };

/// The space between cards.
const _between = 12.0;

/// How many cards fit side by side in a [width]. Fewer in large text.
int _cardsBeside(BuildContext context, double width) {
  final least = MediaQuery.textScalerOf(context).scale(130);
  return min(3, max(1, (width + _between) ~/ (least + _between)));
}

/// The cards of [courses], below and beside each other.
class _Cards extends StatelessWidget {
  const _Cards(this.courses);

  final List<JoinedCourse> courses;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, space) {
      final beside = _cardsBeside(context, space.crossAxisExtent);
      return SliverList.separated(
        itemCount: (courses.length / beside).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: _between),
        itemBuilder: (context, row) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _between,
            children: [
              for (var i = row * beside; i < (row + 1) * beside; i++)
                Expanded(
                  child: i < courses.length
                      ? _card(context, courses[i])
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      );
    },
  );

  /// Opens the page of [course], and asks again how far the learner is
  /// afterwards.
  static Future<void> _open(BuildContext context, Course course) {
    final from = Texts.of(context).dashboardLearnAllCourses;
    return context.read<AllCoursesCubit>().comeBackFrom(
      Navigator.of(context).push(CourseScreen.route(course, from: from)),
    );
  }

  static Widget _card(BuildContext context, JoinedCourse joined) => CourseCard(
    joined.course,
    key: ValueKey(joined.course.id),
    onOpen: () => _open(context, joined.course),
    dates: courseDates(context, joined.course),
    progress: joined.progress,
  );
}

/// Where the first cards will be, while the app waits for the courses.
class _CardsOutline extends StatelessWidget {
  const _CardsOutline();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceDim;
    final card = Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(color: color),
          ),
          for (final width in [0.8, 0.5])
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: OutlineBlock(width: width, height: 14),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
    return Outline(
      child: LayoutBuilder(
        builder: (context, space) => Column(
          spacing: _between,
          children: [
            for (var row = 0; row < 2; row++)
              Row(
                spacing: _between,
                children: [
                  for (
                    var i = 0;
                    i < _cardsBeside(context, space.maxWidth);
                    i++
                  )
                    Expanded(child: card),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
