import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'keyboard_press.dart';
import 'look.dart';

/// Makes anything a button, such as a picture or a line of text. What a screen
/// reader says about it is up to whoever uses it, with a [MergeSemantics] around
/// both, because a button of an iPhone stands for itself otherwise.
class Pressable extends StatelessWidget {
  const Pressable({
    required this.onPress,
    required this.child,
    this.corners = BorderRadius.zero,
    super.key,
  });

  /// Null while there is nothing to press.
  final VoidCallback? onPress;
  final BorderRadius corners;
  final Widget child;

  @override
  Widget build(BuildContext context) => usesCupertino(context)
      ? KeyboardLine(
          shape: RoundedSuperellipseBorder(borderRadius: corners),
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            onPressed: onPress,
            child: child,
          ),
        )
      // The ripple needs something to be drawn on, in front of the page.
      : Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: onPress, borderRadius: corners, child: child),
        );
}
