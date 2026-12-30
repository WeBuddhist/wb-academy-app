import 'package:material_ui/material_ui.dart';

/// Lets someone with a keyboard, as many iPads have, reach [child] and press it.
/// Cupertino's buttons can do that themselves, but its rows and alerts can't.
class KeyboardPress extends StatefulWidget {
  const KeyboardPress({
    required this.onPress,
    required this.child,
    this.shape = const RoundedRectangleBorder(),
    super.key,
  });

  final VoidCallback onPress;
  final Widget child;

  /// Of the line around it while a press would go to it.
  final OutlinedBorder shape;

  @override
  State<KeyboardPress> createState() => _KeyboardPressState();
}

class _KeyboardPressState extends State<KeyboardPress> {
  bool _isNext = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          widget.onPress();
          return null;
        },
      ),
    },
    onShowFocusHighlight: (isNext) => setState(() => _isNext = isNext),
    child: _Line(shows: _isNext, shape: widget.shape, child: widget.child),
  );
}

/// Shows where someone with a keyboard is, for a [child] that a keyboard reaches
/// by itself, without showing it.
class KeyboardLine extends StatefulWidget {
  const KeyboardLine({required this.child, required this.shape, super.key});

  final Widget child;
  final OutlinedBorder shape;

  @override
  State<KeyboardLine> createState() => _KeyboardLineState();
}

class _KeyboardLineState extends State<KeyboardLine> {
  bool _isInside = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onMode);
    super.dispose();
  }

  void _onMode(FocusHighlightMode _) => setState(() {});

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (isInside) => setState(() => _isInside = isInside),
    child: _Line(
      // Not for someone who touches the screen.
      shows:
          _isInside &&
          FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
      shape: widget.shape,
      child: widget.child,
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.shows, required this.shape, required this.child});

  final bool shows;
  final OutlinedBorder shape;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: ShapeDecoration(
      shape: shape.copyWith(
        side: shows
            ? BorderSide(
                color: Theme.of(context).colorScheme.secondary,
                width: 3,
              )
            : BorderSide.none,
      ),
    ),
    child: child,
  );
}
