import 'package:material_ui/material_ui.dart';

import 'cupertino_pill.dart';
import 'look.dart';
import 'shown_whole.dart';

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
  Widget build(BuildContext context) => ShownWhole(
    chosen: chosen,
    child: usesCupertino(context)
        ? MergeSemantics(
            child: Semantics(
              button: true,
              selected: chosen,
              child: CupertinoPill(name, chosen: chosen, onPressed: onChoose),
            ),
          )
        : _chip(context),
  );

  Widget _chip(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final foreground = chosen ? colors.onSecondary : colors.onSurface;
    return ChoiceChip(
      label: Text(name),
      labelStyle: textTheme.labelLarge!.copyWith(color: foreground),
      color: WidgetStatePropertyAll(
        chosen ? colors.secondary : colors.surfaceContainer,
      ),
      checkmarkColor: foreground,
      side: BorderSide(
        color: chosen ? colors.secondary : colors.outlineVariant,
      ),
      selected: chosen,
      onSelected: (_) => onChoose(),
    );
  }
}
