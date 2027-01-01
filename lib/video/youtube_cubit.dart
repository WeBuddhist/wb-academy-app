import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/web_pages.dart';
import '../course/video_source.dart';
import 'playback.dart';
import 'video_cubit.dart';

/// Plays a video in YouTube's own player, on a small page of ours.
class YouTubeCubit extends VideoCubit {
  /// [appId] is what the stores call the app, and [language] that of the buttons.
  /// Calls [_onLink] when the learner presses a link, such as to the video on
  /// YouTube's own site.
  YouTubeCubit(
    this._pages,
    this._video, {
    required String appId,
    required this._language,
    required super.start,
    required super.onStop,
    required this._onLink,
  }) : _address = 'https://${appId.toLowerCase()}/';

  static const _pageScript = 'assets/video_page.js';

  final WebPages _pages;
  final YouTubeVideo _video;
  final String _language;
  final void Function(Uri address) _onLink;

  /// Where the page says it is. YouTube reads from it which app this is, and
  /// plays nothing without.
  final String _address;
  late final view = _pages.newVideoView(
    onFullScreen: (video, end) {
      if (state.isPlaying) _run('goOn()');
      fullScreen.value = (video: video, isUpright: _isUpright, end: end);
    },
    onFullScreenEnd: () => fullScreen.value = null,
  );

  bool _isUpright = false;

  bool _isReady = false;

  /// Whether YouTube's player is there. Until then it does nothing.
  bool _hasPlayer = false;

  /// Where the learner wants to go once it is. Null if they haven't said so.
  Duration? _wanted;

  /// Without [plays], it doesn't start by itself.
  @override
  Future<void> open({bool plays = true}) async {
    _hasPlayer = false;
    stay(Doing.opening);
    expectSoon();
    try {
      if (!_isReady) await _prepare();
      _isReady = true;
      final script = await rootBundle.loadString(_pageScript);
      if (isClosed) return;
      await view.loadHtmlString(_page(script, plays: plays), baseUrl: _address);
    } on PlatformException {
      // Such as an Android phone without a web view.
      fail(VideoProblem.other);
    }
  }

  @override
  void pause() => _run('pause()');

  @override
  void seek(Duration position) {
    if (_hasPlayer) {
      _run('seek(${position.inMilliseconds / 1000})');
    } else {
      _wanted = position;
    }
  }

  @override
  Future<void> close() {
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

  /// A message from the script in the page.
  void _hear(Object? message) {
    if (isClosed) return;
    switch (message) {
      case {'type': 'ready'}:
        expectNothing();
        _hasPlayer = true;
        stay(Doing.paused);
        if (_wanted case final wanted?) seek(wanted);
        _wanted = null;
        if (isAway) pause();
      case {
        'type': 'playback',
        'is': final String doing,
        'position': final num position,
        'duration': final num duration,
      }:
        follow(
          Playback(
            doing: Doing.values.byName(doing),
            position: _seconds(position),
            duration: _seconds(duration),
          ),
        );
      case {'type': 'shape', 'isUpright': final bool isUpright}:
        _isUpright = isUpright;
      case {'type': 'failed', 'why': final String why}:
        fail(VideoProblem.named(why));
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
      unawaited(open(plays: state.isPlaying));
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
