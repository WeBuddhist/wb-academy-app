import 'package:material_ui/material_ui.dart';

import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';

/// Makes a row for something in a course, called [name]. Its [icon] gives way to
/// a mark if it [isDone] or [isLocked], or to a [picture] that shows that itself.
/// [howFar] says to a screen reader how far the learner is, if it isn't done.
/// [about] says what kind it is or where it is, and [due] when it is due.
GroupRow contentRow(
  BuildContext context,
  String name, {
  AppIcon? icon,
  required bool isDone,
  required Future<void> Function() onTap,
  Widget? picture,
  String? howFar,
  bool isLocked = false,
  String? about,
  String? due,
  bool isLate = false,
}) {
  final texts = Texts.of(context);
  final last = isLocked ? texts.courseCourseContainerProgressLocked : due;
  return GroupRow(
    icon: switch (null) {
      _ when picture != null => null,
      _ when isLocked => AppIcon.locked,
      _ when isDone => AppIcon.done,
      _ => icon,
    },
    picture: picture,
    title: Text(name, style: const TextStyle().forNames),
    meaning: isDone ? texts.courseCourseContainerProgressCompleted : howFar,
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
