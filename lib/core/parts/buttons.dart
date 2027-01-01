import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../motion.dart';
import 'app_icon.dart';
import 'bar_text.dart';
import 'look.dart';
import 'wait.dart';

/// For the main thing to do on a page, in saffron. As wide as there is space.
class MainButton extends StatelessWidget {
  const MainButton({
    required this.onPressed,
    required this.child,
    this.busy = false,
    super.key,
  });

  /// Null while it can't be pressed. So for every button here.
  final VoidCallback? onPressed;
  final Widget child;

  /// Whether the app is doing it already. It can't be pressed again then.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final onPressed = busy ? null : this.onPressed;
    final child = AnimatedSwitcher(
      duration: motion(context, quick),
      child: busy ? const Wait() : this.child,
    );
    if (!usesCupertino(context)) {
      return FilledButton(onPressed: onPressed, child: child);
    }
    final colors = Theme.of(context).colorScheme;
    return _WideCupertinoButton(
      background: colors.primary,
      letters: colors.onPrimary,
      onPressed: onPressed,
      child: child,
    );
  }
}

/// The colours of an [OtherButton] that belongs to someone else.
typedef ButtonColors = ({Color background, Color border, Color letters});

/// For something else to do on a page. As wide as there is space.
class OtherButton extends StatelessWidget {
  const OtherButton({
    required this.onPressed,
    required this.child,
    this.icon,
    this.colors,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;

  /// They stay when it can't be pressed. The app's own, if none are given.
  final ButtonColors? colors;

  @override
  Widget build(BuildContext context) =>
      usesCupertino(context) ? _cupertino(context) : _material(context);

  Widget _cupertino(BuildContext context) {
    final app = Theme.of(context).colorScheme;
    final colors = this.colors;
    return _WideCupertinoButton(
      // An iPhone has no outlines, so the button must differ from what is behind.
      // The app's own are never used on a white card.
      background:
          colors?.background ??
          switch (app.brightness) {
            Brightness.light => app.surfaceContainer,
            Brightness.dark => app.surfaceDim,
          },
      disabledBackground: colors?.background,
      border: colors?.border,
      letters: colors?.letters ?? app.onSurface,
      disabledLetters: colors?.letters,
      onPressed: onPressed,
      child: _WithIcon(icon: icon, child: child),
    );
  }

  Widget _material(BuildContext context) => OutlinedButton.icon(
    style: switch (colors) {
      final colors? => OutlinedButton.styleFrom(
        backgroundColor: colors.background,
        disabledBackgroundColor: colors.background,
        foregroundColor: colors.letters,
        disabledForegroundColor: colors.letters,
        side: BorderSide(color: colors.border),
      ),
      null => null,
    },
    onPressed: onPressed,
    icon: icon,
    label: child,
  );
}

/// Words that do something, such as leading to another page.
class LinkButton extends StatelessWidget {
  const LinkButton({
    required this.onPressed,
    required this.child,
    this.icon,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final AppIcon? icon;

  @override
  Widget build(BuildContext context) {
    final icon = switch (this.icon) {
      final icon? => Icon(icon.of(context)),
      null => null,
    };
    if (!usesCupertino(context)) {
      return TextButton.icon(onPressed: onPressed, icon: icon, label: child);
    }
    final colors = Theme.of(context).colorScheme;
    return _SaidAsButton(
      enabled: onPressed != null,
      child: CupertinoButton(
        padding: const EdgeInsets.all(8),
        minimumSize: const Size.square(48),
        foregroundColor: onPressed == null ? faded(context) : colors.secondary,
        onPressed: onPressed,
        child: _WithIcon(icon: icon, child: child),
      ),
    );
  }
}

/// An [icon] that does something. It has no words, so a screen reader says
/// [label].
class IconAction extends StatelessWidget {
  const IconAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.size,
    this.waits = false,
    super.key,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onPressed;

  /// Whether a sign turns in place of the [icon]. It can still be pressed.
  final bool waits;

  /// The app's own, if none is given. So for the [size] too.
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    if (!usesCupertino(context)) {
      return IconButton(
        tooltip: label,
        color: color,
        iconSize: size,
        icon: waits ? _wait(size ?? 24) : Icon(icon.of(context)),
        onPressed: onPressed,
      );
    }
    final colors = Theme.of(context).colorScheme;
    return _SaidAsButton(
      enabled: onPressed != null,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(48),
        foregroundColor: onPressed == null
            ? faded(context)
            : color ?? colors.onSurfaceVariant,
        onPressed: onPressed,
        child: waits
            ? Semantics(label: label, child: _wait(size ?? 22))
            : Icon(icon.of(context), size: size ?? 22, semanticLabel: label),
      ),
    );
  }

  /// The sign, with as much space as the icon has.
  Widget _wait(double size) => SizedBox.square(
    dimension: size,
    child: Center(
      child: Wait(size: size * 2 / 3, color: color),
    ),
  );
}

/// Leads back to the page before, named [to] if it has a name.
class GoBack extends StatelessWidget {
  const GoBack({this.to, super.key});

  final String? to;

  @override
  Widget build(BuildContext context) {
    if (!usesCupertino(context)) return const BackButton();
    final back = MaterialLocalizations.of(context).backButtonTooltip;
    final style = CupertinoTheme.of(context).textTheme.navActionTextStyle;
    return ConstrainedBox(
      constraints: BoxConstraints(
        // The name of a page can be long. The other half of the bar is for the
        // name of the page that shows.
        maxWidth: to == null
            ? double.infinity
            : MediaQuery.widthOf(context) / 2,
      ),
      child: _SaidAsButton(
        enabled: true,
        child: CupertinoButton(
          padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
          minimumSize: const Size.square(48),
          onPressed: () => Navigator.maybePop(context),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(
                AppIcon.back.cupertino,
                size: 28,
                // What is written beside it is only where it leads.
                semanticLabel: to == null ? null : back,
              ),
              Flexible(
                // As the iPhone's own, it doesn't grow much.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: BarText(to ?? back, style: style),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideCupertinoButton extends StatelessWidget {
  const _WideCupertinoButton({
    required this.background,
    required this.letters,
    required this.onPressed,
    required this.child,
    this.disabledBackground,
    this.disabledLetters,
    this.border,
  });

  final Color background;
  final Color letters;
  final Color? disabledBackground;
  final Color? disabledLetters;
  final Color? border;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final button = _SaidAsButton(
      enabled: onPressed != null,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        minimumSize: const Size.fromHeight(50),
        borderRadius: Brand.controlCorners,
        color: background,
        disabledColor: disabledBackground ?? onSurface.withValues(alpha: 0.12),
        foregroundColor: onPressed == null
            ? disabledLetters ?? faded(context)
            : letters,
        onPressed: onPressed,
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
          child: child,
        ),
      ),
    );
    return switch (border) {
      final border? => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(
            borderRadius: Brand.controlCorners,
            side: BorderSide(color: border),
          ),
        ),
        child: button,
      ),
      null => button,
    };
  }
}

/// Words of a button, after an icon if there is one.
class _WithIcon extends StatelessWidget {
  const _WithIcon({required this.icon, required this.child});

  final Widget? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (icon) {
    final icon? => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        icon,
        Flexible(child: child),
      ],
    ),
    null => child,
  };
}

/// Tells a screen reader what Cupertino's buttons leave out: where one ends, and
/// whether it can be pressed.
class _SaidAsButton extends StatelessWidget {
  const _SaidAsButton({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, button: true, enabled: enabled, child: child);
}
