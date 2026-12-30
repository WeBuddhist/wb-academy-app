import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/page_body.dart';
import '../core/parts/segments.dart';
import '../core/parts/wait.dart';
import '../core/problem_or_outline.dart';
import '../l10n/texts.dart';
import 'all_contents.dart';
import 'assignments_list.dart';
import 'content_list.dart';
import 'course_cubit.dart';
import 'videos_list.dart';

/// What the learner chose to see on the Content tab. The page of the course keeps
/// it while another tab is open.
class ContentChoices {
  ContentList list = ContentList.all;

  /// The sections that the learner opened or closed, by id, and whether each is
  /// open now.
  final sections = <String, bool>{};

  /// On which lists the completed parts show. On the first one they are closed,
  /// and so not in the way.
  final showsCompleted = {ContentList.all};
}

/// What is in a course: everything, only its videos, or only its assignments.
class ContentTab extends StatefulWidget {
  const ContentTab(
    this.course, {
    required this.choices,
    required this.sides,
    super.key,
  });

  final Course course;
  final ContentChoices choices;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  State<ContentTab> createState() => _ContentTabState();
}

class _ContentTabState extends State<ContentTab> {
  @override
  Widget build(BuildContext context) {
    final ContentTab(:course, :choices, :sides) = widget;
    final texts = Texts.of(context);
    final state = context.watch<CourseCubit>().state;
    final home = state.answer;
    final list = choices.list;
    final showsCompleted = choices.showsCompleted.contains(list);
    void showCompleted(bool shows) => setState(
      () => shows
          ? choices.showsCompleted.add(list)
          : choices.showsCompleted.remove(list),
    );
    return SliverMainAxisGroup(
      slivers: [
        PagePart(
          sides: sides,
          top: 16,
          child: Segments(
            names: {for (final it in ContentList.values) it: it.name(texts)},
            chosen: list,
            onChoose: (list) => setState(() => choices.list = list),
          ),
        ),
        ProblemOrOutline(
          state,
          isUnsure: home == null,
          outline: const _ContentOutline(),
          onTryAgain: context.read<CourseCubit>().refresh,
          sides: sides,
          top: 16,
        ),
        if (home != null)
          switch (list) {
            ContentList.all => AllContents(
              course,
              home,
              openOrClosed: choices.sections,
              onOpen: (section, {required isOpen}) =>
                  setState(() => choices.sections[section.id] = isOpen),
              showsCompleted: showsCompleted,
              onShowCompleted: showCompleted,
              sides: sides,
            ),
            ContentList.videos => VideosList(
              course,
              home.contents,
              showsCompleted: showsCompleted,
              onShowCompleted: showCompleted,
              sides: sides,
            ),
            ContentList.assignments => AssignmentsList(
              course,
              home,
              showsCompleted: showsCompleted,
              onShowCompleted: showCompleted,
              sides: sides,
            ),
          },
      ],
    );
  }
}

/// Where the sections will be, while the app waits for them.
class _ContentOutline extends StatelessWidget {
  const _ContentOutline();

  @override
  Widget build(BuildContext context) => Outline(
    child: Column(
      spacing: 12,
      children: [
        for (var section = 0; section < 3; section++)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                spacing: 20,
                children: [
                  OutlineBlock(width: 0.5, height: 18),
                  OutlineBlock(width: 0.8, height: 14),
                  OutlineBlock(width: 0.7, height: 14),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
