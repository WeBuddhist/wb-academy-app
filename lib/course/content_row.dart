import 'package:material_ui/material_ui.dart';

import '../core/course_dates.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'contents.dart';

/// Makes a row for something in a course, called [name]. Its [icon] gives way to
/// a mark if it [isDone] or [isLocked]. [about] says what kind it is or where it
/// is, and [due] when it is due.
GroupRow contentRow(
  BuildContext context,
  String name, {
  required AppIcon icon,
  required bool isDone,
  required Future<void> Function() onTap,
  bool isLocked = false,
  String? about,
  String? due,
  bool isLate = false,
}) {
  final texts = Texts.of(context);
  final last = isLocked ? texts.courseCourseContainerProgressLocked : due;
  return GroupRow(
    icon: switch (null) {
      _ when isLocked => AppIcon.locked,
      _ when isDone => AppIcon.done,
      _ => icon,
    },
    title: Text(name, style: const TextStyle().forNames),
    meaning: isDone ? texts.courseCourseContainerProgressCompleted : null,
    note: about == null && last == null
        ? null
        : Text.rich(
            TextSpan(
              children: [
                TextSpan(text: about),
                if (about != null && last != null) const TextSpan(text: ' · '),
                TextSpan(
                  text: last,
                  style: isLate
                      ? TextStyle(color: Theme.of(context).colorScheme.error)
                      : null,
                ),
              ],
            ),
            style: const TextStyle().forNames,
          ),
    onTap: onTap,
  );
}

/// Makes a [contentRow] for [subsection], which says when it is due unless there
/// is nothing left to do in it. Nothing is due any more in a course that
/// [hasEnded].
GroupRow subsectionRow(
  BuildContext context,
  Subsection subsection, {
  required String? about,
  required bool isDone,
  required bool hasEnded,
  required Future<void> Function() onTap,
}) {
  final texts = Texts.of(context);
  final now = DateTime.now();
  final Subsection(:isLocked, :isAssignment) = subsection;
  final hasNothingLeft =
      isDone ||
      subsection.units.isEmpty ||
      isAssignment && subsection.isHandedIn;
  final due = hasNothingLeft || isLocked || hasEnded ? null : subsection.due;
  final isLate = due?.isBefore(now) ?? false;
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
    due: switch (due) {
      null => null,
      _ when isLate =>
        '${texts.courseCourseDatesPastDue}: ${dayInWords(context, due)}',
      _ => dueInWords(context, due, now),
    },
    isLate: isLate,
    onTap: onTap,
  );
}
