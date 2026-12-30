import 'package:flutter/widgets.dart';

/// Does something when the learner comes back to the app while [child] is open.
/// Since they left, they may have done something on the website, and what was due
/// tomorrow may be late.
class ComesBack extends StatefulWidget {
  const ComesBack({required this.onComeBack, required this.child, super.key});

  final VoidCallback onComeBack;
  final Widget child;

  @override
  State<ComesBack> createState() => _ComesBackState();
}

class _ComesBackState extends State<ComesBack> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onShow: () => widget.onComeBack());
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
