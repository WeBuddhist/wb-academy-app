import 'dart:math';
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import 'app_icon.dart';
import 'keyboard_press.dart';
import 'look.dart';

/// The bar with the tabs. [open] is the one open now. It floats above the page,
/// which shows behind and beside it and must leave room for it at its end.
///
/// The phones' own bars can't float, so this is ours: see-through on an iPhone,
/// as Apple's are since iOS 26, and with a shadow on Android.
class PageTabs extends StatelessWidget {
  const PageTabs({
    required this.tabs,
    required this.open,
    required this.onOpen,
    super.key,
  });

  /// Two or more.
  final List<PageTab> tabs;
  final int open;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final cupertino = usesCupertino(context);
    final edges = MediaQuery.paddingOf(context);
    // Both leave the line free that someone swipes to go home. An iPhone keeps
    // more space around it than it needs.
    final below = cupertino && edges.bottom > 0
        ? max(16.0, edges.bottom - 12)
        : edges.bottom + 12;
    final row = _row(context);
    return Stack(
      children: [
        const Positioned.fill(child: _Fade()),
        Padding(
          padding: EdgeInsets.fromLTRB(
            edges.left + 16,
            0,
            edges.right + 16,
            below,
          ),
          child: Center(
            heightFactor: 1,
            child: cupertino ? _Glass(child: row) : _Raised(child: row),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: Stack(
      children: [
        Positioned.fill(
          child: _OpenMark(at: open, of: tabs.length),
        ),
        Semantics(
          role: SemanticsRole.tabBar,
          container: true,
          explicitChildNodes: true,
          // All as wide as the widest.
          child: IntrinsicWidth(
            child: Row(
              children: [
                for (final (index, tab) in tabs.indexed)
                  Expanded(
                    child: _Tab(
                      tab,
                      place: MaterialLocalizations.of(context)
                          .tabLabel(tabIndex: index + 1, tabCount: tabs.length),
                      open: index == open,
                      onTap: () => onOpen(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// One of the [PageTabs]. [openIcon] shows while its page is open.
class PageTab {
  const PageTab({
    required this.label,
    required this.icon,
    required this.openIcon,
  });

  final String label;
  final AppIcon icon;
  final AppIcon openIcon;
}

/// Makes the page fade out below the bar, so that its words don't run into those
/// in the bar.
class _Fade extends StatelessWidget {
  const _Fade();

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context).colorScheme.surface;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [page.withValues(alpha: 0), page],
          ),
        ),
      ),
    );
  }
}

/// The bar on an iPhone.
class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        shadows: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 20,
            // Or it shows through the bar.
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceContainer.withValues(alpha: 0.85),
              shape: StadiumBorder(
                side: BorderSide(color: colors.outlineVariant, width: 0.5),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The bar on Android.
class _Raised extends StatelessWidget {
  const _Raised({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer,
      elevation: 6,
      shadowColor: colors.shadow,
      clipBehavior: Clip.antiAlias,
      shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
      child: child,
    );
  }
}

/// The colour behind the open tab. It moves to the next one.
class _OpenMark extends StatelessWidget {
  const _OpenMark({required this.at, required this.of});

  final int at;
  final int of;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedAlign(
      alignment: AlignmentDirectional(2 * at / (of - 1) - 1, 0),
      duration: motion(context, gentle),
      curve: Curves.easeOutCubic,
      child: FractionallySizedBox(
        widthFactor: 1 / of,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: usesCupertino(context)
                ? colors.secondary.withValues(alpha: 0.12)
                : colors.secondaryContainer,
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(
    this.tab, {
    required this.place,
    required this.open,
    required this.onTap,
  });

  final PageTab tab;

  /// Which of how many it is, for a screen reader.
  final String place;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final cupertino = usesCupertino(context);
    final letters = switch ((open, cupertino)) {
      (false, _) => colors.onSurfaceVariant,
      (true, true) => colors.secondary,
      (true, false) => colors.onSecondaryContainer,
    };
    final style = cupertino
        ? CupertinoTheme.of(context).textTheme.tabLabelTextStyle
        : textTheme.labelMedium!;
    final face = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 96),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon((open ? tab.openIcon : tab.icon).of(context), color: letters),
            // It grows a little. The phones' own don't.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Text(
                tab.label,
                style: style.copyWith(color: letters),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        selected: open,
        child: Stack(
          children: [
            cupertino
                ? KeyboardPress(
                    onPress: onTap,
                    shape: const StadiumBorder(),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: face,
                    ),
                  )
                : InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: onTap,
                    child: face,
                  ),
            Semantics(label: place),
          ],
        ),
      ),
    );
  }
}
