import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/problem_text.dart';
import '../l10n/texts.dart';
import 'course_card.dart';
import 'current_course_card.dart';
import 'learn_cubit.dart';
import 'my_courses.dart';

/// The Learn tab: the learner's courses.
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  /// A tablet leaves space on both sides.
  static const _widest = 800.0;

  @override
  Widget build(BuildContext context) {
    final LearnState(:courses, :problem) = context.watch<LearnCubit>().state;
    final texts = Texts.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, screen) {
          final side = max(16.0, (screen.maxWidth - _widest) / 2);
          final sides = EdgeInsets.symmetric(horizontal: side);
          Widget part(double top, Widget child) => SliverPadding(
            padding: sides.copyWith(top: top),
            sliver: SliverToBoxAdapter(child: child),
          );
          return RefreshIndicator(
            onRefresh: context.read<LearnCubit>().refresh,
            child: CustomScrollView(
              // Can be pulled down even if everything fits.
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                part(
                  24,
                  Text(texts.dashboardLearnTitle, style: text.headlineLarge),
                ),
                if (problem != null) part(0, _TryAgain(problem.explain(texts))),
                if (courses == null && problem == null)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: _Waiting()),
                  ),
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
                    // Pictures that are still missing get another chance.
                    CurrentCourseCard(current, key: ObjectKey(courses)),
                  ),
                if (courses != null && courses.others.isNotEmpty) ...[
                  part(
                    32,
                    Text(texts.dashboardHeaderCourses, style: text.titleLarge),
                  ),
                  SliverToBoxAdapter(
                    child: _Others(courses.others, sides: sides),
                  ),
                ],
                const SliverPadding(padding: EdgeInsets.only(top: 24)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => CircularProgressIndicator(
    semanticsLabel: Texts.of(context).coreAccessibilityPleaseWait,
  );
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
        Icon(Icons.school_outlined, size: 72, color: theme.colorScheme.outline),
        const SizedBox(height: 16),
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

/// Says why the newest courses aren't here.
class _TryAgain extends StatelessWidget {
  const _TryAgain(this.why);

  final String why;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ProblemText(why),
      TextButton(
        onPressed: context.read<LearnCubit>().refresh,
        child: Text(Texts.of(context).coreViewSnackbarTryAgainBtn),
      ),
    ],
  );
}

/// The other courses, side by side.
class _Others extends StatelessWidget {
  const _Others(this.courses, {required this.sides});

  final List<Course> courses;
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    // Large text needs wide cards, but the next one should peek in.
    final width = min(
      MediaQuery.textScalerOf(context).scale(180),
      MediaQuery.sizeOf(context).width * 0.8,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: sides.copyWith(top: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final course in courses)
              SizedBox(
                // Its picture gets another chance after each answer.
                key: ObjectKey(course),
                width: width,
                child: CourseCard(course),
              ),
          ],
        ),
      ),
    );
  }
}
