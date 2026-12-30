import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/page_body.dart';
import '../core/parts/tab_page.dart';
import '../core/server/server_cubit.dart';
import '../l10n/texts.dart';
import 'all_courses_screen.dart';
import 'course_card.dart';
import 'current_course_card.dart';
import 'learn_cubit.dart';
import 'learn_repository.dart';
import 'no_courses.dart';
import 'problem_card.dart';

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

  /// Opens the page with all courses. It can find one that isn't here yet, so this
  /// page asks again afterwards.
  Future<void> _openAllCourses() async {
    final learn = context.read<LearnCubit>();
    await Navigator.of(context)
        .push(AllCoursesScreen.route(context.read<LearnRepository>()));
    await learn.comeBack();
  }

  @override
  Widget build(BuildContext context) {
    final ServerState(answer: courses, :busy, :problem) = context
        .watch<LearnCubit>()
        .state;
    final refresh = context.read<LearnCubit>().refresh;
    final texts = Texts.of(context);
    return TabPage(
      title: texts.dashboardLearnTitle,
      onRefresh: refresh,
      slivers: (sides) => [
        if (problem != null)
          PagePart(
            sides: sides,
            top: 16,
            child: ProblemCard(problem, busy: busy, onTryAgain: refresh),
          ),
        if (courses == null && problem == null)
          PagePart(sides: sides, top: 16, child: const CurrentCourseOutline()),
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
            child: CurrentCourseCard(current, key: ValueKey(current.course.id)),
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
                  onPressed: _openAllCourses,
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
                  from: Texts.of(context).dashboardLearnTitle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
