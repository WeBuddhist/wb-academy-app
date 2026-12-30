import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/notice_box.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/parts/row_group.dart';
import '../core/problem_or_outline.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import '../lesson/lesson_screen.dart';
import 'content_groups.dart';
import 'content_row.dart';
import 'contents.dart';
import 'course_cubit.dart';
import 'course_home.dart';

/// Opens the unit at [place] or, if it is locked, the page that says why. [from]
/// is the name of the page before.
Future<void> openUnit(
  BuildContext context,
  Place place, {
  required Course course,
  required String from,
}) => place.subsection.isLocked
    ? openSubsection(context, place.subsection.id, course: course, from: from)
    : Navigator.of(context).push(LessonScreen.route(place, from: from));

/// Opens the page of the subsection called [id]. [from] is the name of the page
/// before.
Future<void> openSubsection(
  BuildContext context,
  String id, {
  required Course course,
  required String from,
}) => Navigator.of(context).push(
  SubsectionScreen.route(
    context.read<CourseCubit>(),
    id,
    course: course,
    from: from,
  ),
);

/// The units of a subsection, or why the learner can't open them yet.
class SubsectionScreen extends StatelessWidget {
  const SubsectionScreen._(this.id, {required this.course, required this.from});

  /// [cubit] is that of the course, which stays open below this page.
  static Route<void> route(
    CourseCubit cubit,
    String id, {
    required Course course,
    required String from,
  }) => MaterialPageRoute(
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: SubsectionScreen._(id, course: course, from: from),
    ),
  );

  final String id;
  final Course course;

  /// The name of the page before.
  final String from;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final cubit = context.watch<CourseCubit>();
    final home = cubit.state.answer;
    // Staff can take it away while it is open.
    final found = home?.contents.subsection(id);
    return NextPage(
      from: from,
      onRefresh: cubit.refresh,
      slivers: (sides) => [
        ProblemOrOutline(
          cubit.state,
          isUnsure: false,
          outline: const SizedBox.shrink(),
          onTryAgain: cubit.refresh,
          sides: sides,
          top: 0,
        ),
        if (home != null && found != null)
          PagePart(
            sides: sides,
            top: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                _title(context, found),
                if (found.subsection.isLocked)
                  _whyLocked(context, home, found.subsection)
                else if (found.subsection.units.isNotEmpty)
                  _units(context, home, found),
              ],
            ),
          ),
        if (found == null ||
            found.subsection.units.isEmpty && !found.subsection.isLocked)
          NothingListed(texts.courseErrorCoursewareUnavailable, sides: sides),
      ],
    );
  }

  Widget _title(BuildContext context, PlacedSubsection found) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          found.section.name,
          style: textTheme.titleMedium!.forNames.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        Heading(
          child: Text(found.subsection.name, style: textTheme.headlineMedium),
        ),
      ],
    );
  }

  Widget _whyLocked(
    BuildContext context,
    CourseHome home,
    Subsection subsection,
  ) {
    final texts = Texts.of(context);
    final first = subsection.prerequisite;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        NoticeBox(
          first == null
              ? texts.courseCourseContainerProgressLocked
              : texts.courseLockedContentDescription(first.name),
          icon: AppIcon.locked,
        ),
        // Staff can hide what is to be completed first.
        if (first != null && home.contents.subsection(first.id) != null)
          MainButton(
            onPressed: () => openSubsection(
              context,
              first.id,
              course: course,
              from: subsection.name,
            ),
            child: Text(texts.courseLockedContentGoToPrerequisite),
          ),
      ],
    );
  }

  Widget _units(BuildContext context, CourseHome home, PlacedSubsection found) {
    final (:section, :subsection) = found;
    return RowGroup(
      rows: [
        for (final unit in subsection.units)
          contentRow(
            context,
            unit.name,
            icon: switch (null) {
              _ when unit.hasVideo => AppIcon.video,
              _ when unit.givesPoints => AppIcon.assignment,
              _ when unit.hasDiscussion => AppIcon.discussions,
              _ => AppIcon.text,
            },
            isDone: home.isUnitDone(unit),
            onTap: () => openUnit(
              context,
              Place(section, subsection, unit),
              course: course,
              from: subsection.name,
            ),
          ),
      ],
    );
  }
}
