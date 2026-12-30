import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import 'app_icon.dart';
import 'bar_text.dart';

/// One of a few things to choose from in a row on an iPhone, which has nothing
/// like it. What it is for a screen reader depends on the row.
class CupertinoPill extends StatelessWidget {
  const CupertinoPill(
    this.name, {
    required this.chosen,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String name;
  final AppIcon? icon;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = chosen ? colors.onSecondary : colors.onSurface;
    final text = CupertinoTheme.of(context).textTheme.textStyle;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(48),
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: motion(context, quick),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: ShapeDecoration(
          color: chosen ? colors.secondary : colors.surfaceContainer,
          shape: StadiumBorder(
            side: BorderSide(
              color: chosen ? colors.secondary : colors.outlineVariant,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (icon case final icon?)
              Icon(icon.cupertino, size: 18, color: foreground),
            BarText(
              name,
              style: text.copyWith(
                fontSize: text.fontSize! * 15 / 17,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
