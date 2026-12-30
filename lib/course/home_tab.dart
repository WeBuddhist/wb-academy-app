import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/go_on_button.dart';
import '../core/notice_box.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/page_body.dart';
import '../core/parts/wait.dart';
import '../core/problem_or_outline.dart';
import '../l10n/texts.dart';
import '../lesson/lesson_screen.dart';
import 'contents.dart';
import 'course_cubit.dart';
import 'course_home.dart';
import 'course_tab.dart';
import 'home_cards.dart';
import 'swiped_cards.dart';

/// Course home: where to go on, and how the learner is doing.
class HomeTab extends StatelessWidget {
  const HomeTab(
    this.course, {
    required this.sides,
    required this.onOpenTab,
    super.key,
  });

  final Course course;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;
  final ValueChanged<CourseTab> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CourseCubit>().state;
    final home = state.answer;
    return SliverMainAxisGroup(
      slivers: [
        if (course.hasEndedAt(DateTime.now()))
          PagePart(
            sides: sides,
            top: 16,
            child: NoticeBox(
              Texts.of(context).courseCourseHomeEnded,
              icon: AppIcon.dates,
            ),
          ),
        ProblemOrOutline(
          state,
          isUnsure: home == null,
          outline: const _HomeOutline(),
          onTryAgain: context.read<CourseCubit>().refresh,
          sides: sides,
          top: 16,
        ),
        if (home != null)
          // The results take longer.
          ..._home(
            context,
            home,
            isWaiting: state.busy && home.results == null,
          ),
      ],
    );
  }

  List<Widget> _home(
    BuildContext context,
    CourseHome home, {
    required bool isWaiting,
  }) {
    final texts = Texts.of(context);
    final CourseHome(:contents, :goOn, :results) = home;
    void open(Place place) =>
        Navigator.of(context)
            .push(LessonScreen.route(place, from: course.name));
    if (goOn == null) {
      return [
        PagePart(
          sides: sides,
          top: 24,
          child: Text(
            texts.courseErrorCoursewareUnavailable,
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }
    return [
      PagePart(
        sides: sides,
        top: 16,
        child: GoOnButton(
          started: home.lastDone != null,
          unit: goOn.unit.name,
          onPressed: () => open(goOn),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.only(top: 20),
        sliver: SliverToBoxAdapter(
          child: SwipedCards(
            sides: sides,
            cards: {
              texts.courseCourseContainerProgressTitle: CompletionCard(
                home,
                isWaiting: isWaiting,
                onOpen: open,
                onOpenTab: onOpenTab,
              ),
              texts.courseCourseContentVideos: VideosCard(
                contents,
                onOpen: open,
                onOpenTab: onOpenTab,
              ),
              texts.courseCourseContentAssignments: AssignmentsCard(
                contents,
                hasEnded: course.hasEndedAt(DateTime.now()),
                onOpen: open,
                onOpenTab: onOpenTab,
              ),
              if (isWaiting || results?.grades != null)
                texts.courseCourseCarouselGrades: GradesCard(
                  home,
                  onOpenTab: onOpenTab,
                ),
            },
          ),
        ),
      ),
    ];
  }
}

/// Where the button and the first card will be, while the app waits for them.
class _HomeOutline extends StatelessWidget {
  const _HomeOutline();

  @override
  Widget build(BuildContext context) => const Outline(
    child: Column(
      spacing: 24,
      children: [
        OutlineBlock(width: 1, height: 72, corners: Brand.controlCorners),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              spacing: 16,
              children: [
                OutlineBlock(width: 0.6, height: 24),
                OutlineBlock(width: 1, height: 6),
                OutlineBlock(width: 0.8, height: 14),
                OutlineBlock(
                  width: 1,
                  height: 64,
                  corners: Brand.controlCorners,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
