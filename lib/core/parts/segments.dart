import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'keyboard_press.dart';
import 'look.dart';

/// Lets someone switch between two or three lists on a page, whose [names] are
/// short enough to be beside each other. For longer or more names, see `Filters`.
class Segments<T extends Object> extends StatelessWidget {
  const Segments({
    required this.names,
    required this.chosen,
    required this.onChoose,
    super.key,
  });

  final Map<T, String> names;
  final T chosen;
  final ValueChanged<T> onChoose;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: usesCupertino(context) ? _cupertino(context) : _material(context),
  );

  Widget _cupertino(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return KeyboardLine(
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(9)),
      ),
      child: CupertinoSlidingSegmentedControl(
        groupValue: chosen,
        backgroundColor: colors.surfaceDim,
        thumbColor: colors.secondary,
        children: {
          for (final MapEntry(key: value, value: name) in names.entries)
            value: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: textTheme.labelLarge!.copyWith(
                  color: value == chosen
                      ? colors.onSecondary
                      : colors.onSurface,
                ),
              ),
            ),
        },
        onValueChanged: (value) => onChoose(value!),
      ),
    );
  }

  Widget _material(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return SegmentedButton(
      segments: [
        for (final MapEntry(key: value, value: name) in names.entries)
          ButtonSegment(
            value: value,
            label: Text(name, textAlign: TextAlign.center),
          ),
      ],
      selected: {chosen},
      onSelectionChanged: (chosen) => onChoose(chosen.single),
      showSelectedIcon: false,
      expandedInsets: EdgeInsets.zero,
      style: SegmentedButton.styleFrom(
        textStyle: textTheme.labelLarge,
        backgroundColor: colors.surfaceContainer,
        foregroundColor: colors.onSurface,
        selectedBackgroundColor: colors.secondary,
        selectedForegroundColor: colors.onSecondary,
        side: BorderSide(color: colors.outline),
        minimumSize: const Size.fromHeight(48),
      ),
    );
  }
}
