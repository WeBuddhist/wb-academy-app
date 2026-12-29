import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import 'app_icon.dart';
import 'cupertino_rows.dart';
import 'keyboard_press.dart';
import 'look.dart';

/// A coloured row that stands on its own on a card and leads to what it is
/// about.
class NoticeRow extends StatelessWidget {
  const NoticeRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.note,
    this.urgent = false,
    super.key,
  });

  final AppIcon icon;
  final Text title;
  final Text? note;

  /// Red, for what must not be missed.
  final bool urgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final background = urgent ? colors.errorContainer : colors.surface;
    final letters = urgent ? colors.onErrorContainer : null;
    if (!usesCupertino(context)) {
      return ListTile(
        shape: const RoundedRectangleBorder(borderRadius: Brand.controlCorners),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        horizontalTitleGap: 12,
        tileColor: background,
        textColor: letters,
        iconColor: letters,
        leading: Icon(icon.of(context)),
        title: title,
        subtitle: note,
        trailing: Icon(AppIcon.leadsOn.of(context)),
        onTap: onTap,
      );
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: ClipRSuperellipse(
          borderRadius: Brand.controlCorners,
          child: KeyboardPress(
            onPress: onTap,
            shape: const RoundedSuperellipseBorder(
              borderRadius: Brand.controlCorners,
            ),
            child: CupertinoListTile(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              leadingSize: 24,
              leadingToTitle: 12,
              leading: Icon(
                icon.of(context),
                size: 22,
                color: letters ?? colors.onSurfaceVariant,
              ),
              title: WholeText(
                style: textTheme.bodyMedium!.copyWith(color: letters),
                child: title,
              ),
              subtitle: switch (note) {
                final note? => WholeText(
                  style: textTheme.bodyMedium!.copyWith(
                    color: letters ?? colors.onSurfaceVariant,
                  ),
                  child: note,
                ),
                null => null,
              },
              trailing: Icon(
                AppIcon.leadsOn.of(context),
                size: 17,
                color: letters ?? colors.outline,
              ),
              backgroundColor: background,
              backgroundColorActivated: colors.surfaceDim,
              onTap: onTap,
            ),
          ),
        ),
      ),
    );
  }
}
