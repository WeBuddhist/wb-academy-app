import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'cupertino_rows.dart';
import 'look.dart';

/// Rows that belong together, such as the settings on the Profile tab.
class RowGroup extends StatelessWidget {
  const RowGroup({required this.rows, super.key});

  final List<GroupRow> rows;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return CupertinoRows(
        children: [
          for (final row in rows)
            CupertinoRow(
              // Apple's own have words alone for what can't be undone.
              icon: row.risky ? null : row.icon,
              title: Text(row.title),
              value: row.value,
              trailing: row.leadsOn ? AppIcon.leadsOn : null,
              risky: row.risky,
              onTap: row.onTap,
            ),
        ],
      );
    }
    return Card(
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(height: 1),
            ListTile(
              leading: Icon(row.icon.of(context)),
              title: Text(row.title),
              subtitle: row.value,
              trailing: row.leadsOn ? Icon(AppIcon.leadsOn.of(context)) : null,
              onTap: row.onTap,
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
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.leadsOn = true,
    this.risky = false,
  });

  final AppIcon icon;
  final String title;

  /// What is chosen now, for a setting.
  final Text? value;

  /// Whether it opens something else, which an arrow then shows.
  final bool leadsOn;

  /// Whether someone could regret it, such as logging out.
  final bool risky;
  final Future<void> Function() onTap;
}
