import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/course_dates.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../l10n/texts.dart';
import 'content_row.dart';
import 'contents.dart';
import 'subsection_screen.dart';

/// Makes a row that leads to [subsection] from a list of what is in [course].
/// [about] says what kind it is or where it is.
///
/// It says when it is due unless there is nothing left to do in it. In a course
/// that has ended nothing is due any more.
GroupRow subsectionRow(
  BuildContext context,
  Subsection subsection, {
  required Course course,
  required String? about,
  required bool isDone,
}) {
  final texts = Texts.of(context);
  final now = DateTime.now();
  final Subsection(:isLocked, :isAssignment) = subsection;
  final hasNothingLeft =
      isDone ||
      (isAssignment ? subsection.nextToHandIn == null : subsection.isEmpty);
  final due = hasNothingLeft || isLocked || course.hasEndedAt(now)
      ? null
      : subsection.due;
  final isLate = due?.isBefore(now) ?? false;
  final dueWhen = due == null ? null : dueInWords(context, due, now);
  return contentRow(
    context,
    subsection.name,
    icon: switch (null) {
      _ when isLate => AppIcon.late,
      _ when isAssignment => AppIcon.assignment,
      _ => AppIcon.subsection,
    },
    isDone: isDone,
    isLocked: isLocked,
    about: about,
    due: isLate ? '${texts.courseCourseDatesPastDue}: $dueWhen' : dueWhen,
    isLate: isLate,
    onTap: () => openSubsection(context, subsection.id, from: course.name),
  );
}
