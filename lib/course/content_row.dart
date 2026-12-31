import 'package:material_ui/material_ui.dart';

import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';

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
