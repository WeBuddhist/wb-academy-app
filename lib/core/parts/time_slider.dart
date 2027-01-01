import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// A time in something that plays, such as 1:05.
String clock(Duration time) {
  String two(int number) => '$number'.padLeft(2, '0');
  final seconds = two(time.inSeconds % 60);
  return time.inHours > 0
      ? '${time.inHours}:${two(time.inMinutes % 60)}:$seconds'
      : '${time.inMinutes}:$seconds';
}

/// How far something that plays is, such as 1:05 / 2:30.
String clockOf(Duration time, Duration end) => '${clock(time)} / ${clock(end)}';

/// Shows how far something that plays is, and lets someone move it. It is light,
/// to lie on a dark picture.
class TimeSlider extends StatelessWidget {
  const TimeSlider(
    this.time, {
    required this.end,
    required this.step,
    required this.label,
    required this.onHold,
    required this.onMove,
    super.key,
  });

  final Duration time;
  final Duration end;

  /// How far a screen reader moves it at once.
  final Duration step;

  /// What a screen reader says that it is.
  final String label;

  /// Hears where someone holds it, before they let go.
  final ValueChanged<Duration> onHold;
  final ValueChanged<Duration> onMove;

  @override
  Widget build(BuildContext context) {
    final most = max(1.0, end.inMilliseconds.toDouble());
    final value = time.inMilliseconds.toDouble().clamp(0.0, most);
    final later = time + step > end ? end : time + step;
    final earlier = time > step ? time - step : Duration.zero;
    void hold(double to) => onHold(Duration(milliseconds: to.round()));
    void letGo(double to) => onMove(Duration(milliseconds: to.round()));
    return Semantics(
      container: true,
      slider: true,
      label: label,
      value: clockOf(time, end),
      increasedValue: clockOf(later, end),
      decreasedValue: clockOf(earlier, end),
      onIncrease: () => onMove(later),
      onDecrease: () => onMove(earlier),
      excludeSemantics: true,
      child: usesCupertino(context)
          ? Stack(
              alignment: Alignment.center,
              children: [
                // The iPhone's own line can't be seen on a dark picture.
                Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: Colors.white38,
                ),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoSlider(
                    value: value,
                    max: most,
                    activeColor: Theme.of(context).colorScheme.primary,
                    onChanged: hold,
                    onChangeEnd: letGo,
                  ),
                ),
              ],
            )
          : Slider(
              value: value,
              max: most,
              inactiveColor: Colors.white38,
              onChanged: hold,
              onChangeEnd: letGo,
            ),
    );
  }
}
