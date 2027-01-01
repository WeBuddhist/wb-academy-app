import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'video_cubit.dart';

/// Fills the screen with the video for as long as its player wants that.
class FullScreen extends StatefulWidget {
  const FullScreen({required this.child, super.key});

  /// The page below.
  final Widget child;

  @override
  State<FullScreen> createState() => _FullScreenState();
}

class _FullScreenState extends State<FullScreen> {
  late final _wanted = context.read<VideoCubit>().fullScreen;
  Route<void>? _route;

  @override
  void initState() {
    super.initState();
    _wanted.addListener(_change);
  }

  void _change() {
    if (_route case final route?) route.navigator?.removeRoute(route);
    _route = null;
    if (_wanted.value case final wanted?) {
      if (!mounted) return wanted.end();
      final route = _route = PageRouteBuilder(
        pageBuilder: (_, _, _) =>
            _Filled(wanted, from: MediaQuery.orientationOf(context)),
      );
      unawaited(Navigator.of(context).push(route));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The whole screen, without the clock and the phone's own buttons. A wide video
/// turns it sideways.
class _Filled extends StatefulWidget {
  const _Filled(this.wanted, {required this.from});

  final FullScreenVideo wanted;

  /// How the screen was before.
  final Orientation from;

  @override
  State<_Filled> createState() => _FilledState();
}

class _FilledState extends State<_Filled> {
  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    if (widget.wanted.isUpright) return;
    if (widget.from == Orientation.portrait) {
      // An iPhone goes back to what it was told before this, also if the learner
      // holds it differently.
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]),
      );
    }
    unawaited(
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
  }

  // Also when the sign-in ends meanwhile, which closes all pages.
  @override
  void dispose() {
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      ),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    // The player then says that full screen is over.
    onPopInvokedWithResult: (hasLeft, _) {
      if (!hasLeft) widget.wanted.end();
    },
    // Buttons on the video need it.
    child: Material(color: Colors.black, child: widget.wanted.video),
  );
}
