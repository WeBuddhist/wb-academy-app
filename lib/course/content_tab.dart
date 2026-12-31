import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/page_body.dart';
import '../core/parts/segments.dart';
import '../core/problem_or_outline.dart';
import '../l10n/texts.dart';
import 'all_contents.dart';
import 'assignments_list.dart';
import 'content_cubit.dart';
import 'content_groups.dart';
import 'content_list.dart';
import 'course_cubit.dart';
import 'videos_list.dart';

/// What is in a course: everything, only its videos, or only its assignments.
class ContentTab extends StatelessWidget {
  const ContentTab(this.course, {required this.sides, super.key});

  final Course course;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final cubit = context.watch<CourseCubit>();
    final standing = cubit.state.answer;
    final list = context.select((ContentCubit it) => it.state.list);
    return SliverMainAxisGroup(
      slivers: [
        PagePart(
          sides: sides,
          top: 16,
          child: Segments(
            names: {for (final it in ContentList.values) it: it.name(texts)},
            chosen: list,
            onChoose: context.read<ContentCubit>().choose,
          ),
        ),
        ProblemOrOutline(
          cubit.state,
          isUnsure: standing == null,
          outline: const ContentOutline(),
          onTryAgain: cubit.refresh,
          sides: sides,
          top: 16,
        ),
        if (standing != null)
          switch (list) {
            ContentList.all => AllContents(course, standing, sides: sides),
            ContentList.videos => VideosList(
              course,
              standing.contents,
              sides: sides,
            ),
            ContentList.assignments => AssignmentsList(
              course,
              standing,
              isWaiting: cubit.isWaitingForResults,
              sides: sides,
            ),
          },
      ],
    );
  }
}
