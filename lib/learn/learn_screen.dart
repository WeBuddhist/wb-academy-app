import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/comes_back.dart';
import '../core/course.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/page_body.dart';
import '../core/parts/tab_page.dart';
import '../core/problem_or_outline.dart';
import '../course/course_screen.dart';
import '../l10n/texts.dart';
import 'all_courses_screen.dart';
import 'course_card.dart';
import 'current_course_card.dart';
import 'learn_cubit.dart';
import 'learn_repository.dart';
import 'no_courses.dart';

/// The Learn tab: the learner's courses.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  /// Opens [page], and asks again afterwards. The learner can have completed
  /// something there, or the app can have found a course that isn't here yet.
  static Future<void> _open(BuildContext context, Route<void> page) =>
      context.read<LearnCubit>().comeBackFrom(Navigator.of(context).push(page));

  /// Opens the page of [course], and what is at [goOnAt] on top of it.
  static Future<void> _openCourse(
    BuildContext context,
    Course course, {
    String? goOnAt,
  }) => _open(
    context,
    CourseScreen.route(
      course,
      from: Texts.of(context).dashboardLearnTitle,
      goOnAt: goOnAt,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LearnCubit>().state;
    final courses = state.answer;
    final refresh = context.read<LearnCubit>().refresh;
    final texts = Texts.of(context);
    return ComesBack(
      onComeBack: context.read<LearnCubit>().comeBack,
      child: TabPage(
        title: texts.dashboardLearnTitle,
        onRefresh: refresh,
        slivers: (sides) => [
          ProblemOrOutline(
            state,
            isUnsure: courses == null,
            outline: const CurrentCourseOutline(),
            onTryAgain: refresh,
            sides: sides,
            top: 16,
          ),
          if (courses != null && courses.isEmpty)
            NoCourses(
              sides: sides,
              message: texts.dashboardLearnNoCoursesViewNoCourses,
              note: texts.dashboardEmptySubtitle,
            ),
          if (courses?.current case final current?)
            PagePart(
              sides: sides,
              top: 16,
              child: CurrentCourseCard(
                current,
                key: ValueKey(current.course.id),
                onOpen: () => _openCourse(context, current.course),
                onGoOn: () => _openCourse(
                  context,
                  current.course,
                  goOnAt: current.lastDone,
                ),
              ),
            ),
          if (courses != null && courses.others.isNotEmpty) ...[
            PagePart(
              sides: sides,
              top: 32,
              // Below each other if they don't fit side by side.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Heading.ofPart(
                    child: Text(
                      texts.dashboardHeaderCourses,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  LinkButton(
                    onPressed: () => _open(
                      context,
                      AllCoursesScreen.route(context.read<LearnRepository>()),
                    ),
                    child: Text(
                      texts.dashboardLearnViewAllCourses(courses.count),
                    ),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(child: _Others(courses.others, sides: sides)),
          ],
        ],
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
              SizedBox(
                width: width,
                child: CourseCard(
                  course,
                  onOpen: () => LearnScreen._openCourse(context, course),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
