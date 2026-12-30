import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import 'look.dart';

/// Lets someone pick which part of a list to see. In some languages the names are
/// too long for one screen, so they move sideways.
class Filters<T> extends StatelessWidget {
  const Filters({
    required this.names,
    required this.chosen,
    required this.onChoose,
    required this.sides,
    super.key,
  });

  /// What each filter is called.
  final Map<T, String> names;
  final T chosen;
  final ValueChanged<T> onChoose;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: sides,
    child: Row(
      spacing: 8,
      children: [
        for (final MapEntry(key: filter, value: name) in names.entries)
          _Filter(
            name,
            chosen: filter == chosen,
            onChoose: () => onChoose(filter),
          ),
      ],
    ),
  );
}

class _Filter extends StatelessWidget {
  const _Filter(this.name, {required this.chosen, required this.onChoose});

  final String name;
  final bool chosen;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    void choose() {
      onChoose();
      _showWhole(context);
    }

    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final background = chosen ? colors.secondary : colors.surfaceContainer;
    final foreground = chosen ? colors.onSecondary : colors.onSurface;
    final edge = BorderSide(
      color: chosen ? colors.secondary : colors.outlineVariant,
    );
    if (!usesCupertino(context)) {
      return ChoiceChip(
        label: Text(name),
        labelStyle: textTheme.labelLarge!.copyWith(color: foreground),
        color: WidgetStatePropertyAll(background),
        checkmarkColor: foreground,
        side: edge,
        selected: chosen,
        onSelected: (_) => choose(),
      );
    }
    final text = CupertinoTheme.of(context).textTheme.textStyle;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: chosen,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(48),
          onPressed: choose,
          child: AnimatedContainer(
            duration: motion(context, quick),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: ShapeDecoration(
              color: background,
              shape: StadiumBorder(side: edge),
            ),
            child: Text(
              name,
              style: text.copyWith(
                fontSize: text.fontSize! * 15 / 17,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Moves the filters if the edge of the screen cuts this one off.
  static void _showWhole(BuildContext context) {
    final filter = context.findRenderObject()! as RenderBox;
    const beside = 16.0;
    filter.showOnScreen(
      rect: Rect.fromLTRB(
        -beside,
        0,
        filter.size.width + beside,
        filter.size.height,
      ),
      duration: motion(context, gentle),
      curve: Curves.easeOutCubic,
    );
  }
}
