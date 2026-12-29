import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'cupertino_rows.dart';
import 'look.dart';

/// Lets someone pick one of [options] from a sheet at the bottom of the screen.
///
/// Returns null if they close it without picking.
Future<T?> choose<T>(
  BuildContext context, {
  required String title,
  required Map<T, Text> options,
  required T current,
}) {
  if (usesCupertino(context)) {
    return Navigator.of(context, rootNavigator: true).push(
      _CupertinoSheet<T>(
        half: _fitsInHalf(context, options.length),
        dim: CupertinoDynamicColor.resolve(
          kCupertinoModalBarrierColor,
          context,
        ),
        closeLabel: MaterialLocalizations.of(context).closeButtonLabel,
        builder: (context, scroll) => _CupertinoChoices(
          title: title,
          options: options,
          current: current,
          scroll: scroll,
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            for (final MapEntry(key: option, value: text) in options.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: text,
                selected: option == current,
                trailing: option == current
                    ? Icon(AppIcon.chosen.of(context))
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Whether a sheet with that many [choices] needs no more than half the screen.
bool _fitsInHalf(BuildContext context, int choices) {
  const titleAndSpace = 130;
  final text = CupertinoTheme.of(context).textTheme.textStyle;
  final line =
      MediaQuery.textScalerOf(context).scale(text.fontSize!) * text.height!;
  return titleAndSpace + choices * (line + CupertinoRow.space) <
      MediaQuery.heightOf(context) / 2;
}

/// A short list takes half the screen, as in the iPhone's own sheets. It closes
/// when someone pulls it down or touches the page behind it.
class _CupertinoSheet<T> extends CupertinoSheetRoute<T> {
  _CupertinoSheet({
    required bool half,
    required this.dim,
    required this.closeLabel,
    required ScrollableWidgetBuilder builder,
  }) : super(scrollableBuilder: builder, topGap: half ? 0.5 : 0.08);

  /// Lies over the page behind.
  final Color dim;
  final String closeLabel;

  @override
  Color get barrierColor => dim;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => closeLabel;
}

class _CupertinoChoices<T> extends StatelessWidget {
  const _CupertinoChoices({
    required this.title,
    required this.options,
    required this.current,
    required this.scroll,
  });

  /// On a tablet, the rows don't get wider than this.
  static const _widest = 640.0;

  final String title;
  final Map<T, Text> options;
  final T current;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // In the dark a shade lighter than the page, which it would blend with.
    final (sheet, rows) = switch (colors.brightness) {
      Brightness.light => (colors.surface, colors.surfaceContainer),
      Brightness.dark => (colors.surfaceContainer, colors.surface),
    };
    final edges = MediaQuery.viewPaddingOf(context);
    return ColoredBox(
      color: sheet,
      child: LayoutBuilder(
        builder: (context, space) {
          final side = max(
            16.0,
            (space.maxWidth - edges.horizontal - _widest) / 2,
          );
          return Column(
            children: [
              const _Handle(),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: EdgeInsets.fromLTRB(
                    edges.left + side,
                    8,
                    edges.right + side,
                    edges.bottom + 16,
                  ),
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ),
                        // Or a screen reader takes it for part of the title.
                        Semantics(container: true, child: const _Close()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    CupertinoRows(
                      color: rows,
                      children: [
                        for (final MapEntry(key: option, value: text)
                            in options.entries)
                          CupertinoRow(
                            title: text,
                            chosen: option == current,
                            trailing: option == current ? AppIcon.chosen : null,
                            onTap: () async => Navigator.pop(context, option),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Shows that the sheet can be pulled down. Cupertino's own can't be seen in
/// the dark.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 5,
    margin: const EdgeInsets.only(top: 6),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
      borderRadius: const BorderRadius.all(Radius.circular(3)),
    ),
  );
}

/// Closes the sheet for someone who can't pull it down.
class _Close extends StatelessWidget {
  const _Close();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(48),
      onPressed: () => Navigator.pop(context),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceDim,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: 30,
          child: Icon(
            CupertinoIcons.xmark,
            size: 15,
            color: colors.onSurfaceVariant,
            semanticLabel: MaterialLocalizations.of(context).closeButtonLabel,
          ),
        ),
      ),
    );
  }
}
