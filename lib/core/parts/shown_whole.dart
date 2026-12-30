import 'package:flutter/widgets.dart';

import '../motion.dart';

/// Moves the row that [child] is in when [child] becomes the [chosen] one and the
/// edge of the screen cuts it off.
class ShownWhole extends StatefulWidget {
  const ShownWhole({required this.chosen, required this.child, super.key});

  final bool chosen;
  final Widget child;

  @override
  State<ShownWhole> createState() => _ShownWholeState();
}

class _ShownWholeState extends State<ShownWhole> {
  @override
  void didUpdateWidget(ShownWhole before) {
    super.didUpdateWidget(before);
    if (!widget.chosen || before.chosen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show();
    });
  }

  void _show() {
    final child = context.findRenderObject()! as RenderBox;
    const beside = 16.0;
    child.showOnScreen(
      rect: Rect.fromLTRB(
        -beside,
        0,
        child.size.width + beside,
        child.size.height,
      ),
      duration: motion(context, gentle),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
