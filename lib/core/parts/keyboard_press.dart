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
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: widget.shape.copyWith(
          side: _isNext
              ? BorderSide(
                  color: Theme.of(context).colorScheme.secondary,
                  width: 3,
                )
              : BorderSide.none,
        ),
      ),
      child: widget.child,
    ),
  );
}
