import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import 'app_icon.dart';
import 'keyboard_press.dart';

/// Rows that belong together, in one white block, as in the iPhone's settings.
class CupertinoRows extends StatelessWidget {
  const CupertinoRows({required this.children, this.color, super.key});

  /// What is behind the rows. As on a card, if none is given.
  final Color? color;
  final List<CupertinoRow> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = this.color ?? colors.surfaceContainer;
    return ClipRSuperellipse(
      borderRadius: Brand.cardCorners,
      child: CupertinoListSection.insetGrouped(
        margin: EdgeInsets.zero,
        backgroundColor: color,
        decoration: BoxDecoration(color: color),
        separatorColor: colors.outlineVariant,
        // Lines start where the text does.
        dividerMargin: CupertinoRow._side,
        additionalDividerMargin: children.any((row) => row.icon != null)
            ? CupertinoRow._iconSize + CupertinoRow._iconToTitle
            : 0,
        children: children,
      ),
    );
  }
}

/// A row in [CupertinoRows].
class CupertinoRow extends StatelessWidget {
  const CupertinoRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.value,
    this.valueBelow = false,
    this.trailing,
    this.chosen,
    this.risky = false,
    super.key,
  });

  static const _side = 16.0;
  static const _iconSize = 28.0;
  static const _iconToTitle = 12.0;

  /// Above and below the text together.
  static const space = 24.0;

  /// With larger text than this, [value] doesn't fit beside [title].
  static const largestBeside = 1.3;

  final Widget title;
  final AppIcon? icon;

  /// What is chosen now, or what else to know.
  final Widget? value;

  /// Whether [value] is always below [title], and not only in large text.
  final bool valueBelow;
  final AppIcon? trailing;

  /// Whether this is the choice made, for a row that is a choice.
  final bool? chosen;

  /// Red and in the middle, for what someone could regret.
  final bool risky;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = CupertinoTheme.of(context).textTheme.textStyle;
    final beside =
        !valueBelow &&
        MediaQuery.textScalerOf(context).scale(1) <= largestBeside;
    final value = switch (this.value) {
      final value? => WholeText(
        style: style.copyWith(color: colors.onSurfaceVariant),
        child: value,
      ),
      null => null,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: chosen,
        child: KeyboardPress(
          onPress: onTap,
          // As the block's own, which would cut off square ones.
          shape: const RoundedSuperellipseBorder(
            borderRadius: Brand.cardCorners,
          ),
          child: CupertinoListTile(
            padding: const EdgeInsets.symmetric(
              horizontal: _side,
              vertical: space / 2,
            ),
            leadingSize: _iconSize,
            leadingToTitle: _iconToTitle,
            leading: switch (icon) {
              final icon? => Icon(icon.of(context), color: colors.secondary),
              null => null,
            },
            title: risky
                ? WholeText(
                    style: style.copyWith(color: colors.error),
                    align: TextAlign.center,
                    child: title,
                  )
                : WholeText(style: style, child: title),
            subtitle: beside ? null : value,
            additionalInfo: beside && value != null
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.widthOf(context) * 0.45,
                    ),
                    child: value,
                  )
                : null,
            trailing: switch (trailing) {
              final trailing? => Icon(
                trailing.of(context),
                size: trailing == AppIcon.leadsOn ? 17 : 24,
                color: trailing == AppIcon.leadsOn
                    ? colors.outline
                    : colors.secondary,
              ),
              null => null,
            },
            backgroundColorActivated: colors.surfaceDim,
            // Stays coloured until what it opened is closed.
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

/// Shows all of a text. In Cupertino's own rows it ends with "…" after one line.
class WholeText extends StatelessWidget {
  const WholeText({
    required this.style,
    required this.child,
    this.align,
    super.key,
  });

  final TextStyle style;
  final TextAlign? align;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = DefaultTextStyle(style: style, textAlign: align, child: child);
    return align == null ? text : SizedBox(width: double.infinity, child: text);
  }
}
