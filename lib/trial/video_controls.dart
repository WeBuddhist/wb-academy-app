import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'course_player.dart';

/// The buttons under a course video. YouTube's player has its own.
class VideoControls extends StatefulWidget {
  const VideoControls({
    required this.player,
    required this.isFullScreen,
    required this.onFullScreen,
    super.key,
  });

  final CoursePlayer player;
  final bool isFullScreen;

  /// The learner opens or leaves full screen.
  final ValueChanged<bool> onFullScreen;

  @override
  State<VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<VideoControls> {
  /// Where the learner's finger is, while it moves the slider.
  double? _dragged;

  Future<void> _openSmallWindow() async {
    final messenger = ScaffoldMessenger.of(context);
    if (await widget.player.openSmallWindow()) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('This phone has no small window, or it is turned off'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.player.playback,
    builder: (context, playback, _) {
      final Playback(:position, :duration, :isPlaying) = playback;
      final end = (duration ?? Duration.zero).inMilliseconds.toDouble();
      return Row(
        children: [
          IconButton(
            tooltip: isPlaying ? 'Pause' : 'Play',
            icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
            onPressed: isPlaying ? widget.player.pause : widget.player.play,
          ),
          Text('${clock(position)} / ${clock(duration ?? Duration.zero)}'),
          Expanded(
            child: Slider(
              max: end,
              value: (_dragged ?? position.inMilliseconds.toDouble()).clamp(
                0,
                end,
              ),
              onChanged: (value) => setState(() => _dragged = value),
              onChangeEnd: (value) {
                setState(() => _dragged = null);
                // Turning the slider off until then would be better, but that
                // makes Flutter 3.50.4 fail while a menu closes.
                if (duration == null) return;
                unawaited(
                  widget.player.seek(Duration(milliseconds: value.round())),
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'Small window',
            icon: const Icon(Icons.picture_in_picture_alt),
            onPressed: _openSmallWindow,
          ),
          IconButton(
            tooltip: widget.isFullScreen ? 'Leave full screen' : 'Full screen',
            icon: Icon(
              widget.isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
            ),
            onPressed: () => widget.onFullScreen(!widget.isFullScreen),
          ),
        ],
      );
    },
  );
}

/// A time in a video, such as 1:05.
String clock(Duration time) =>
    '${time.inMinutes}:${'${time.inSeconds % 60}'.padLeft(2, '0')}';
