import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'course_player.dart';
import 'kept_videos.dart';
import 'transcript_view.dart';
import 'trial_server.dart';
import 'video.dart';
import 'video_controls.dart';
import 'video_trial.dart';

/// Plays a video, and shows what we learn about it.
class VideoScreen extends StatefulWidget {
  const VideoScreen({
    required this.trial,
    required this.course,
    required this.video,
    super.key,
  });

  final VideoTrial trial;
  final Course course;
  final Video video;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  static const _watchedAt = 0.8;

  late bool _isWatched = widget.trial.isComplete(widget.video);
  late final _result = VideoResult(widget.video, isComplete: _isWatched);
  late final List<VideoSource> _sources = [
    ?_kept.downloadOf(widget.video),
    ...widget.video.sources,
  ];
  late VideoSource _source = _sources.first;
  late CoursePlayer _player = widget.trial.newPlayer(_source);
  late Duration _keptPosition = _kept.positionOf(widget.video);
  double _speed = 1;
  int? _quality;
  String? _problem;
  bool _isInSmallWindow = false;
  bool _isFullScreen = false;

  /// Keeps one picture while the screen around it changes. The iPhone's small
  /// window belongs to that picture.
  final _picture = GlobalKey();

  KeptVideos get _kept => widget.trial.kept;

  @override
  void initState() {
    super.initState();
    widget.trial.results.add(_result);
    _player.playback.addListener(_follow);
    _open(_keptPosition);
  }

  @override
  void dispose() {
    if (_isFullScreen) _turnPhone(fullScreen: false);
    unawaited(SystemChrome.setPreferredOrientations([]));
    _keepPosition();
    _stop();
    super.dispose();
  }

  void _stop() {
    _player.playback.removeListener(_follow);
    unawaited(_player.dispose());
  }

  void _open(Duration start) {
    _result.log('Opened ${_source.label} at ${clock(start)}');
    unawaited(_player.open(_source.address, start: start));
  }

  void _changeSource(VideoSource source) {
    final start = _player.playback.value.position;
    final needsOtherPlayer = source.isYouTube != _source.isYouTube;
    setState(() {
      _source = source;
      _problem = null;
      if (needsOtherPlayer) {
        _stop();
        _player = widget.trial.newPlayer(source);
        _player.playback.addListener(_follow);
        unawaited(_player.setSpeed(_speed));
        unawaited(_player.setQuality(_quality));
      }
    });
    _open(start);
  }

  void _follow() {
    final Playback(:position, :duration, :isInSmallWindow, :problem) =
        _player.playback.value;
    if (isInSmallWindow != _isInSmallWindow) {
      final change = isInSmallWindow ? 'opened' : 'closed';
      _result.log('Small window $change at ${clock(position)}');
      setState(() => _isInSmallWindow = isInSmallWindow);
      if (_isAppInSmallWindow) _closeWhatIsAbove();
    }
    if (problem != _problem) {
      if (problem != null) _result.log('Problem: $problem');
      setState(() => _problem = problem);
    }
    // The phone can stop the app at any time, without telling it.
    if ((position - _keptPosition).abs() >= const Duration(seconds: 5)) {
      _keepPosition();
    }
    if (_isWatched || duration == null || duration == Duration.zero) return;
    if (position >= duration * _watchedAt) {
      _isWatched = true;
      _result.log('80% reached at ${clock(position)}');
      unawaited(_tellServer());
    }
  }

  void _keepPosition() {
    final Playback(:position, :duration) = _player.playback.value;
    // Until the player knows the video, it says it is at the start.
    if (duration == null) return;
    _keptPosition = position;
    final isOver = position >= duration - const Duration(seconds: 1);
    _kept.keepPosition(widget.video, isOver ? Duration.zero : position);
  }

  Future<void> _tellServer() async {
    void show(String status) {
      _result.status = status;
      if (mounted) setState(() {});
    }

    final VideoTrial(:server, :reported) = widget.trial;
    final id = widget.video.id;
    show('Watched. Telling the server…');
    reported.add(id);
    try {
      await server.markComplete(widget.course, id);
    } on TrialProblem catch (problem) {
      reported.remove(id);
      return show('Watched. ${problem.message}');
    }
    try {
      show(
        await server.hasCompleted(widget.course, id)
            ? 'Watched. The server agrees.'
            : 'Watched, but not on the server.',
      );
    } on TrialProblem catch (problem) {
      show('Watched. ${problem.message}');
    }
  }

  void _setSpeed(double speed) {
    _result.log('Speed ${speed}x');
    _speed = speed;
    unawaited(_player.setSpeed(speed));
  }

  void _setQuality(int? height) {
    _result.log('Quality ${height == null ? 'auto' : '${height}p'}');
    _quality = height;
    unawaited(_player.setQuality(height));
  }

  /// Android makes the whole app small, iPhones only the picture.
  bool get _isAppInSmallWindow =>
      _isInSmallWindow && defaultTargetPlatform == TargetPlatform.android;

  void _closeWhatIsAbove() {
    final screen = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == screen);
  }

  void _setFullScreen(bool fullScreen) {
    setState(() => _isFullScreen = fullScreen);
    _turnPhone(fullScreen: fullScreen);
  }

  static void _turnPhone({required bool fullScreen}) {
    unawaited(
      SystemChrome.setPreferredOrientations([
        if (fullScreen) ...[
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ] else if (defaultTargetPlatform == TargetPlatform.iOS)
          // An iPhone stays sideways until it is told to turn back, and may
          // turn again if every direction is allowed.
          DeviceOrientation.portraitUp,
      ]),
    );
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        fullScreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  void _showEvents() => showModalBottomSheet<void>(
    context: context,
    builder: (_) => ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final event in _result.events) Text(event)],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final picture = KeyedSubtree(key: _picture, child: _player.view);
    if (_isAppInSmallWindow) return picture;

    final controls = switch (_problem) {
      final problem? => ListTile(
        title: Text(
          "The video doesn't play: $problem",
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: TextButton(
          onPressed: () => _open(_player.playback.value.position),
          child: const Text('Try again'),
        ),
      ),
      null when _source.isYouTube => const SizedBox.shrink(),
      null => VideoControls(
        player: _player,
        isFullScreen: _isFullScreen,
        onFullScreen: _setFullScreen,
      ),
    };
    if (_isFullScreen) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, _) => _setFullScreen(false),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: picture),
                controls,
              ],
            ),
          ),
        ),
      );
    }

    // Held sideways, a phone has no room for the rest under the picture.
    final size = MediaQuery.sizeOf(context);
    final isSideways = size.width > size.height;
    final share = isSideways ? 1 : 0;
    return Scaffold(
      appBar: AppBar(title: Text(widget.video.title), actions: _menus()),
      body: SafeArea(
        child: Flex(
          direction: isSideways ? Axis.horizontal : Axis.vertical,
          children: [
            Flexible(
              flex: share,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    flex: share,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: size.height * (isSideways ? 1 : 0.4),
                      ),
                      child: AspectRatio(aspectRatio: 16 / 9, child: picture),
                    ),
                  ),
                  controls,
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  ListTile(
                    title: Text(_result.status),
                    trailing: const Icon(Icons.list),
                    onTap: _showEvents,
                  ),
                  if (widget.video.transcripts.isNotEmpty)
                    Expanded(
                      child: TranscriptView(
                        server: widget.trial.server,
                        transcripts: widget.video.transcripts,
                        player: _player,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _menus() => [
    _Menu(
      name: 'Speed',
      icon: Icons.speed,
      choices: {
        for (final speed in [0.5, 1.0, 1.25, 1.5, 2.0])
          '${speed}x': () => _setSpeed(speed),
      },
    ),
    if (_source.isHls)
      _Menu(
        name: 'Quality',
        icon: Icons.high_quality,
        choices: {
          'Auto': () => _setQuality(null),
          for (final height in [360, 540, 720])
            '${height}p': () => _setQuality(height),
        },
      ),
    _Menu(
      name: 'Source',
      icon: Icons.video_file,
      choices: {
        for (final source in _sources)
          source.label: () => _changeSource(source),
      },
    ),
  ];
}

class _Menu extends StatelessWidget {
  const _Menu({required this.name, required this.icon, required this.choices});

  final String name;
  final IconData icon;
  final Map<String, VoidCallback> choices;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: name,
    icon: Icon(icon),
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      for (final MapEntry(:key, :value) in choices.entries)
        PopupMenuItem(value: value, child: Text(key)),
    ],
  );
}
