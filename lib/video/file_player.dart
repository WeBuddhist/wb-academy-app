import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/choose.dart';
import '../core/parts/filled_page.dart';
import '../core/parts/time_slider.dart';
import '../core/parts/wait.dart';
import '../core/settings/preferences_cubit.dart';
import '../l10n/texts.dart';
import 'file_cubit.dart';
import 'playback.dart';

/// A video of our own, with the buttons for it on top. They go while it plays, and
/// come back when the learner touches it.
class FilePlayer extends StatefulWidget {
  const FilePlayer(this.cubit, {super.key}) : _isFullScreen = false;

  const FilePlayer._inFullScreen(this.cubit) : _isFullScreen = true;

  final FileCubit cubit;
  final bool _isFullScreen;

  @override
  State<FilePlayer> createState() => _FilePlayerState();
}

class _FilePlayerState extends State<FilePlayer> {
  /// How long the buttons stay after the last touch.
  static const _patience = Duration(seconds: 3);

  bool _isTouched = true;
  Timer? _going;

  /// Whether a finger is on the buttons, such as on the slider.
  bool _isHeld = false;

  /// Whether someone with a keyboard is at one of the buttons.
  bool _hasFocus = false;

  /// Whether the buttons show. A screen reader can't touch the video to find them.
  bool get _isShown =>
      _isTouched || _hasFocus || MediaQuery.accessibleNavigationOf(context);

  @override
  void initState() {
    super.initState();
    _stayAWhile();
  }

  @override
  void dispose() {
    _going?.cancel();
    super.dispose();
  }

  void _stayAWhile() {
    _going?.cancel();
    _going = Timer(_patience, () {
      if (!mounted || _isHeld || !widget.cubit.state.isPlaying) return;
      setState(() => _isTouched = false);
    });
  }

  void _letGo(PointerEvent _) {
    _isHeld = false;
    _stayAWhile();
  }

  void _show() {
    setState(() => _isTouched = true);
    _stayAWhile();
  }

  void _touch() => _isTouched ? setState(() => _isTouched = false) : _show();

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _touch,
    excludeFromSemantics: true,
    child: ColoredBox(
      color: Colors.black,
      child: BlocConsumer<FileCubit, Playback>(
        bloc: widget.cubit,
        listenWhen: (before, after) => before.isPlaying != after.isPlaying,
        listener: (_, _) => _show(),
        buildWhen: (before, after) => _isShown || before.doing != after.doing,
        builder: (context, _) {
          final cubit = widget.cubit;
          final player = cubit.player;
          // It is opening, or has given up.
          if (player == null) return const SizedBox.expand();
          return Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: player.value.aspectRatio,
                  child: VideoPlayer(player),
                ),
              ),
              // Otherwise the sign is on the button to pause.
              if (cubit.state.doing == Doing.waiting && !_isShown)
                const Center(child: Wait(size: 32, color: Colors.white)),
              Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: (hasFocus) =>
                    setState(() => _hasFocus = hasFocus),
                child: IgnorePointer(
                  ignoring: !_isShown,
                  child: AnimatedOpacity(
                    opacity: _isShown ? 1 : 0,
                    duration: motion(context, quick),
                    child: Listener(
                      onPointerDown: (_) => _isHeld = true,
                      onPointerUp: _letGo,
                      onPointerCancel: _letGo,
                      child: FilledPage.beside(
                        _Buttons(cubit, isFullScreen: widget._isFullScreen),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Buttons extends StatefulWidget {
  const _Buttons(this.cubit, {required this.isFullScreen});

  /// How far the learner goes back or on at once.
  static const _step = Duration(seconds: 10);

  /// Those of an iPhone.
  static const _speeds = [0.5, 1.0, 1.25, 1.5, 2.0];

  final FileCubit cubit;
  final bool isFullScreen;

  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  /// Where the learner holds the slider. Null if they don't.
  Duration? _held;

  FileCubit get _cubit => widget.cubit;

  void _move(Duration to) {
    setState(() => _held = null);
    _cubit.move(to);
  }

  Future<void> _chooseSpeed(BuildContext context) async {
    final preferences = context.read<PreferencesCubit>();
    final chosen = await choose(
      context,
      title: Texts.of(context).courseVideoSpeed,
      options: {
        for (final speed in _Buttons._speeds)
          speed: Text('${speed.toString().replaceFirst('.0', '')}×'),
      },
      current: preferences.state.videoSpeed,
    );
    if (chosen == null) return;
    preferences.chooseVideoSpeed(chosen);
    _cubit.setSpeed(chosen);
  }

  void _fillScreen() => _cubit.fullScreen.value = (
    video: FilePlayer._inFullScreen(_cubit),
    isUpright: _cubit.player!.value.aspectRatio < 1,
    end: _leaveFullScreen,
  );

  void _leaveFullScreen() => _cubit.fullScreen.value = null;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final Playback(:doing, :isPlaying, :position, :duration) = _cubit.state;
    final shown = _held ?? position;
    Widget button(
      AppIcon icon,
      String label,
      VoidCallback onPressed, {
      double? size,
      bool waits = false,
    }) => IconAction(
      icon: icon,
      label: label,
      onPressed: onPressed,
      color: Colors.white,
      size: size,
      waits: waits,
    );
    return ColoredBox(
      color: Colors.black54,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 16,
                  children: [
                    button(
                      AppIcon.tenBack,
                      texts.courseVideoBack,
                      () => _cubit.move(position - _Buttons._step),
                      size: 32,
                    ),
                    if (isPlaying)
                      button(
                        AppIcon.pause,
                        texts.courseVideoPause,
                        _cubit.pause,
                        size: 48,
                        waits: doing == Doing.waiting,
                      )
                    else
                      button(
                        AppIcon.goOn,
                        texts.courseVideoPlay,
                        _cubit.play,
                        size: 48,
                      ),
                    button(
                      AppIcon.tenOn,
                      texts.courseVideoForward,
                      () => _cubit.move(position + _Buttons._step),
                      size: 32,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(
                        clockOf(shown, duration),
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  button(
                    AppIcon.speed,
                    texts.courseVideoSpeed,
                    () => _chooseSpeed(context),
                  ),
                  if (widget.isFullScreen)
                    button(
                      AppIcon.leaveFullScreen,
                      texts.courseVideoExitFullScreen,
                      _leaveFullScreen,
                    )
                  else
                    button(
                      AppIcon.fullScreen,
                      texts.courseVideoFullScreen,
                      _fillScreen,
                    ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TimeSlider(
                  shown,
                  end: duration,
                  step: _Buttons._step,
                  label: texts.courseVideoPosition,
                  onHold: (to) => setState(() => _held = to),
                  onMove: _move,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
