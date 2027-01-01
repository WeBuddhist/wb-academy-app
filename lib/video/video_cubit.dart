import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/problem.dart';
import '../core/server/server_connection.dart';
import '../core/video_place.dart';
import '../core/web_pages.dart';
import '../course/youtube_video.dart';
import 'playback.dart';

/// What to show in full screen. [isUpright] says whether the video is higher than
/// wide, and [end] goes back to the page.
typedef FullScreenVideo = ({Widget video, bool isUpright, VoidCallback end});

/// Plays a video in YouTube's own player, on a small page of ours.
///
/// It starts by itself, and stops when the learner leaves the app or this closes.
class VideoCubit extends Cubit<Playback> {
  /// [appId] is what the stores call the app, and [language] that of the buttons.
  /// Calls [_onStop] with where the learner is when the video stops, and
  /// [_onLink] when the learner presses a link, such as to the video on
  /// YouTube's own site.
  VideoCubit(
    this._pages,
    this._video, {
    required String appId,
    required this._language,
    required Duration start,
    required this._onStop,
    required this._onLink,
  }) : _address = 'https://${appId.toLowerCase()}/',
       super(Playback(position: start)) {
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _isAway = true;
        // The phone may end the app before the page can answer.
        _keepPlace();
        pause();
        if (_isPlaying) _stay(Doing.paused);
      },
      onShow: () => _isAway = false,
    );
  }

  /// How long YouTube, or the internet, can take before the app says that the video
  /// doesn't play.
  static const _patience = Duration(seconds: 20);

  static const _pageScript = 'assets/video_page.js';

  final WebPages _pages;
  final YouTubeVideo _video;
  final String _language;
  final void Function(VideoPlace place) _onStop;
  final void Function(Uri address) _onLink;

  /// Where the page says it is. YouTube reads from it which app this is, and
  /// plays nothing without.
  final String _address;
  late final AppLifecycleListener _lifecycle;
  late final view = _pages.newVideoView(
    onFullScreen: (video, end) {
      if (_isPlaying) _run('goOn()');
      fullScreen.value = (video: video, isUpright: _isUpright, end: end);
    },
    onFullScreenEnd: () => fullScreen.value = null,
  );

  /// What fills the screen now, on Android. An iPhone does that by itself. Android
  /// can say that it is over after this closed.
  final fullScreen = ValueNotifier<FullScreenVideo?>(null);
  bool _isUpright = false;

  bool _isReady = false;

  /// Whether YouTube's player is there. Until then it does nothing.
  bool _hasPlayer = false;

  /// Where the learner wants to go once it is. Null if they haven't said so.
  Duration? _wanted;

  /// Whether the learner is in another app.
  bool _isAway = false;

  /// Runs while the video doesn't go on.
  Timer? _waiting;

  bool get _isPlaying =>
      state.doing == Doing.playing || state.doing == Doing.waiting;

  /// Opens the video, or tries again. It starts by itself if it [plays].
  Future<void> open({bool plays = true}) async {
    _hasPlayer = false;
    _stay(Doing.opening);
    _wait();
    try {
      if (!_isReady) await _prepare();
      _isReady = true;
      final script = await rootBundle.loadString(_pageScript);
      if (isClosed) return;
      await view.loadHtmlString(_page(script, plays: plays), baseUrl: _address);
    } on PlatformException {
      // Such as an Android phone without a web view.
      _fail(VideoProblem.other);
    }
  }

  void pause() => _run('pause()');

  /// Goes to [position], and plays from there.
  void seek(Duration position) {
    if (_hasPlayer) {
      _run('seek(${position.inMilliseconds / 1000})');
    } else {
      _wanted = position;
    }
  }

  void _wait() {
    _waiting?.cancel();
    _waiting = Timer(_patience, () => _fail(ServerFailure.offline));
  }

  void _keepPlace() {
    if (state.place case final place?) _onStop(place);
  }

  @override
  Future<void> close() {
    _keepPlace();
    _waiting?.cancel();
    _lifecycle.dispose();
    // It would play on in a page that nobody sees.
    unawaited(view.loadRequest(Uri.parse('about:blank')));
    return super.close();
  }

  Future<void> _prepare() async {
    await view.setJavaScriptMode(JavaScriptMode.unrestricted);
    await view.setBackgroundColor(const Color(0xFF000000));
    await view.addJavaScriptChannel(
      'WbVideo',
      onMessageReceived: (message) => _hear(jsonDecode(message.message)),
    );
    // A web view that is too old for it shows every video sideways in full screen.
    await _pages.addScript(
      view,
      await rootBundle.loadString('assets/video_frame.js'),
    );
    await view.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _decide,
        onWebResourceError: _onError,
      ),
    );
  }

  void _run(String script) => unawaited(() async {
    try {
      await view.runJavaScript('wbVideo.$script');
    } on PlatformException {
      // The page isn't there yet, or has gone.
    }
  }());

  /// Changes what the video does, in the same place.
  void _stay(Doing doing, {Problem? problem}) => emit(
    Playback(
      doing: doing,
      position: state.position,
      duration: state.duration,
      problem: problem,
    ),
  );

  void _fail(Problem problem) {
    _waiting?.cancel();
    if (isClosed) return;
    _stay(Doing.paused, problem: problem);
  }

  /// A message from the script in the page.
  void _hear(Object? message) {
    if (isClosed) return;
    switch (message) {
      case {'type': 'ready'}:
        _waiting?.cancel();
        _hasPlayer = true;
        _stay(Doing.paused);
        if (_wanted case final wanted?) seek(wanted);
        _wanted = null;
        if (_isAway) pause();
      case {
        'type': 'playback',
        'is': final String doing,
        'position': final num position,
        'duration': final num duration,
      }:
        emit(
          Playback(
            doing: Doing.values.byName(doing),
            position: _seconds(position),
            duration: _seconds(duration),
          ),
        );
        _waiting?.cancel();
        if (state.doing == Doing.waiting) _wait();
        if (!_isPlaying) _keepPlace();
        // It can have taken longer to begin than the learner stayed.
        if (_isPlaying && _isAway) pause();
      case {'type': 'shape', 'isUpright': final bool isUpright}:
        _isUpright = isUpright;
      case {'type': 'failed', 'why': final String why}:
        _fail(VideoProblem.named(why));
    }
  }

  static Duration _seconds(num value) =>
      Duration(milliseconds: (value * 1000).round());

  NavigationDecision _decide(NavigationRequest request) {
    final address = Uri.tryParse(request.url);
    if (isClosed ||
        !request.isMainFrame ||
        address == null ||
        address.isScheme('about') ||
        request.url == _address) {
      return NavigationDecision.navigate;
    }
    pause();
    _onLink(address);
    return NavigationDecision.prevent;
  }

  void _onError(WebResourceError error) {
    // An iPhone needed the memory. The page is blank until it loads again.
    if (error.errorType == WebResourceErrorType.webContentProcessTerminated) {
      unawaited(open(plays: _isPlaying));
    }
  }

  String _page(String script, {required bool plays}) =>
      '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
  html, body { margin: 0; height: 100%; background: #000; overflow: hidden }
  #video { position: absolute; width: 100%; height: 100%; border: 0 }
</style>
</head>
<body>
<div id="video"></div>
<script>
const wanted = ${jsonEncode({'id': _video.id, 'start': state.position.inMilliseconds / 1000, 'plays': plays, 'language': _language})};
$script
</script>
<script src="https://www.youtube.com/iframe_api" onerror="wbVideo.isOffline()"></script>
</body>
</html>''';
}
