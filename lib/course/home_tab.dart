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
import 'content_groups.dart';
import 'content_list.dart';
import 'contents.dart';
import 'course_cubit.dart';
import 'course_standing.dart';
import 'course_tab.dart';
import 'home_cards.dart';
import 'subsection_screen.dart';
import 'swiped_cards.dart';

/// Course home: where to go on, and how the learner is doing.
class HomeTab extends StatelessWidget {
  const HomeTab(
    this.course, {
    required this.sides,
    required this.onOpenTab,
    required this.onOpenList,
    required this.card,
    required this.onCard,
    super.key,
  });

  final Course course;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;
  final ValueChanged<CourseTab> onOpenTab;

  /// Opens a list on the Content tab.
  final ValueChanged<ContentList> onOpenList;

  /// The card that shows at first, see [SwipedCards].
  final int card;
  final ValueChanged<int> onCard;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CourseCubit>();
    final state = cubit.state;
    final standing = state.answer;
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
          isUnsure: standing == null,
          outline: const _HomeOutline(),
          onTryAgain: cubit.refresh,
          sides: sides,
          top: 16,
        ),
        if (standing != null)
          ..._home(context, standing, isWaiting: cubit.isWaitingForResults),
      ],
    );
  }

  List<Widget> _home(
    BuildContext context,
    CourseStanding standing, {
    required bool isWaiting,
  }) {
    final texts = Texts.of(context);
    final CourseStanding(:contents, :goOn) = standing;
    void open(Place place) => openPlace(context, place, from: course.name);
    if (contents.sections.isEmpty) {
      return [
        NothingListed(texts.courseErrorCoursewareUnavailable, sides: sides),
      ];
    }
    return [
      if (goOn != null)
        PagePart(
          sides: sides,
          top: 16,
          child: GoOnButton(
            started: standing.hasBegun,
            unit: goOn.unit.name,
            onPressed: () => open(goOn),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.only(top: 20),
        sliver: SliverToBoxAdapter(
          child: SwipedCards(
            sides: sides,
            first: card,
            onShow: onCard,
            cards: {
              texts.courseCourseContainerProgressTitle: CompletionCard(
                standing,
                isWaiting: isWaiting,
                onOpen: open,
                onOpenList: onOpenList,
              ),
              texts.courseCourseContentVideos: VideosCard(
                standing,
                onOpen: (video) => openVideo(context, video, from: course.name),
                onOpenList: onOpenList,
              ),
              texts.courseCourseContentAssignments: AssignmentsCard(
                contents,
                hasEnded: course.hasEndedAt(DateTime.now()),
                onOpen: open,
                onOpenList: onOpenList,
              ),
              texts.courseCourseCarouselGrades: GradesCard(
                standing,
                isWaiting: isWaiting,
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
