import 'package:flutter/widgets.dart';

/// How long something small takes to change, such as a button.
const quick = Duration(milliseconds: 150);

/// How long something larger takes to appear or move.
const gentle = Duration(milliseconds: 300);

/// Whether the phone is set to show less movement. What moves should then
/// change at once. Android and iPhone have a setting each.
bool prefersStillness(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

/// [duration], or none for someone who prefers stillness.
Duration motion(BuildContext context, Duration duration) =>
    prefersStillness(context) ? Duration.zero : duration;

/// Lets [child] make room for itself and fade in, so that what is below it
/// doesn't jump.
class Appear extends StatelessWidget {
  const Appear({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: motion(context, gentle),
    curve: Curves.easeOutCubic,
    builder: (_, shown, child) => ClipRect(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        heightFactor: shown,
        child: Opacity(opacity: shown, child: child),
      ),
    ),
    child: child,
  );
}

/// Gives way a little while someone presses it. [builder] gets what to call when
/// that begins and ends, such as for `InkWell.onHighlightChanged`.
class GivesWay extends StatefulWidget {
  const GivesWay({required this.builder, super.key});

  final Widget Function(ValueChanged<bool> onPress) builder;

  @override
  State<GivesWay> createState() => _GivesWayState();
}

class _GivesWayState extends State<GivesWay> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? 0.98 : 1,
    duration: motion(context, quick),
    curve: Curves.easeOut,
    child: widget.builder((pressed) => setState(() => _pressed = pressed)),
  );
}

/// Breathes slowly while the app waits for something.
class Breathing extends StatefulWidget {
  const Breathing({required this.child, super.key});

  final Widget child;

  @override
  State<Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<Breathing>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
    lowerBound: 0.5,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (prefersStillness(context)) {
      _breath
        ..stop()
        ..value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _breath, child: widget.child);
}
