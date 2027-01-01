import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'beside_picture.dart';
import 'cupertino_rows.dart';
import 'look.dart';

/// Rows that belong together, such as the settings on the Profile tab or what is
/// in a section of a course.
class RowGroup extends StatelessWidget {
  const RowGroup({required this.rows, this.edge, super.key});

  final List<GroupRow> rows;

  /// Along the upper edge, such as a bar that says how far the learner is.
  final Widget? edge;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return CupertinoRows(
        edge: edge,
        children: [
          for (final row in rows)
            CupertinoRow(
              // Apple's own have words alone for what can't be undone.
              icon: row.risky ? null : row.icon,
              picture: row.picture,
              title: row.title,
              value: row.note ?? row.value,
              valueBelow: row.note != null,
              trailing: row._trailing,
              meaning: row.meaning,
              isOpen: row.isOpen,
              risky: row.risky,
              onTap: row.onTap,
            ),
        ],
      );
    }
    return Card(
      child: Column(
        children: [
          ?edge,
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(height: 1),
            MergeSemantics(
              child: Semantics(
                expanded: row.isOpen,
                child: ListTile(
                  leading: switch (row.icon) {
                    final icon? => Icon(icon.of(context)),
                    null => null,
                  },
                  title: switch (row.picture) {
                    final picture? => BesidePicture(
                      picture,
                      words: [row.title, ?row._below(context)],
                    ),
                    null => row.title,
                  },
                  subtitle: row.picture == null ? row.note ?? row.value : null,
                  trailing: switch (row._trailing) {
                    final trailing? => Icon(
                      trailing.of(context),
                      semanticLabel: row.meaning,
                    ),
                    null => null,
                  },
                  onTap: row.onTap,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What is in a row of a [RowGroup].
class GroupRow {
  const GroupRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.picture,
    this.value,
    this.note,
    this.meaning,
    this.leadsOn = true,
    this.isOpen,
    this.risky = false,
  }) : assert(value == null || note == null, 'There is room for one of them'),
       assert(icon == null || picture == null, 'There is room for one of them');

  final AppIcon? icon;

  /// In place of the [icon].
  final Widget? picture;
  final Text title;

  /// What is chosen now, for a setting.
  final Text? value;

  /// What else to know. It is always below [title].
  final Text? note;

  /// What a screen reader says after the words, for what the row only shows, such
  /// as a mark. The row needs an arrow for it.
  final String? meaning;

  /// Whether it opens something else, which an arrow then shows.
  final bool leadsOn;

  /// Whether the rows that belong to this one show, if it has any. An arrow then
  /// shows that, instead of [leadsOn].
  final bool? isOpen;

  /// Whether someone could regret it, such as logging out.
  final bool risky;
  final Future<void> Function() onTap;

  /// As below the title of a row without a picture.
  Widget? _below(BuildContext context) => switch (note ?? value) {
    final below? => DefaultTextStyle.merge(
      style: Theme.of(context).textTheme.bodyMedium!
          .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      child: below,
    ),
    null => null,
  };

  AppIcon? get _trailing => switch (isOpen) {
    true => AppIcon.less,
    false => AppIcon.more,
    null => leadsOn ? AppIcon.leadsOn : null,
  };
}
