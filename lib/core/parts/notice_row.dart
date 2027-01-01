import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import 'app_icon.dart';
import 'beside_picture.dart';
import 'cupertino_rows.dart';
import 'look.dart';

/// A coloured row that stands on its own on a card and leads to what it is
/// about.
class NoticeRow extends StatelessWidget {
  const NoticeRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.picture,
    this.note,
    this.meaning,
    this.urgent = false,
    super.key,
  }) : assert(icon == null || picture == null, 'There is room for one of them');

  final AppIcon? icon;

  /// In place of the [icon].
  final Widget? picture;
  final Text title;
  final Text? note;

  /// What a screen reader says after the words, for what the [picture] only shows.
  final String? meaning;

  /// Red, for what must not be missed.
  final bool urgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final background = urgent ? colors.errorContainer : colors.surface;
    final letters = urgent ? colors.onErrorContainer : null;
    final title = WholeText(
      style: textTheme.bodyMedium!.copyWith(color: letters),
      child: this.title,
    );
    final note = switch (this.note) {
      final note? => WholeText(
        style: textTheme.bodyMedium!.copyWith(
          color: letters ?? colors.onSurfaceVariant,
        ),
        child: note,
      ),
      null => null,
    };
    final besidePicture = switch (picture) {
      final picture? => BesidePicture(picture, words: [title, ?note]),
      null => null,
    };
    if (!usesCupertino(context)) {
      return MergeSemantics(
        child: ListTile(
          shape: const RoundedRectangleBorder(
            borderRadius: Brand.controlCorners,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          horizontalTitleGap: 12,
          tileColor: background,
          textColor: letters,
          iconColor: letters,
          leading: switch (icon) {
            final icon? => Icon(icon.of(context)),
            null => null,
          },
          title: besidePicture ?? this.title,
          subtitle: besidePicture == null ? this.note : null,
          trailing: Icon(AppIcon.leadsOn.of(context), semanticLabel: meaning),
          onTap: onTap,
        ),
      );
    }
    return ClipRSuperellipse(
      borderRadius: Brand.controlCorners,
      child: RowButton(
        onPress: onTap,
        corners: Brand.controlCorners,
        child: CupertinoListTile(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          leadingSize: 24,
          leadingToTitle: 12,
          leading: switch (icon) {
            final icon? => Icon(
              icon.of(context),
              size: 22,
              color: letters ?? colors.onSurfaceVariant,
            ),
            null => null,
          },
          title: besidePicture ?? title,
          subtitle: besidePicture == null ? note : null,
          trailing: LeadsOn(color: letters, meaning: meaning),
          backgroundColor: background,
          backgroundColorActivated: colors.surfaceDim,
          onTap: onTap,
        ),
      ),
    );
  }
}
