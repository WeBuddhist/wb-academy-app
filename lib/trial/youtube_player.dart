import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'course_player.dart';

/// Plays a YouTube video in YouTube's own player, on a small page of ours.
///
/// YouTube's rules: draw nothing over the player, never play while it can't be
/// seen, and say which app this is. The quality can only be changed in
/// YouTube's own menu.
class YouTubePlayer implements CoursePlayer {
  /// [appId] is the ID this app is installed under.
  YouTubePlayer({required String appId})
    : _app = Uri.parse('https://${appId.toLowerCase()}/') {
    _lifecycle = AppLifecycleListener(onHide: pause);
    _pageReady = _preparePage();
  }

  /// YouTube reads which app this is from the page's own address. It shows
  /// error 152 or 153 instead of the video if that is wrong or missing.
  final Uri _app;
  late final AppLifecycleListener _lifecycle;
  late final Future<void> _pageReady;
  final _playback = ValueNotifier(const Playback());
  double _speed = 1;

  /// Runs out if the video's page stays silent, such as without internet.
  Timer? _patience;

  final _page = WebViewController.fromPlatformCreationParams(
    WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const {},
          )
        : const PlatformWebViewControllerCreationParams(),
  );

  @override
  ValueListenable<Playback> get playback => _playback;

  @override
  Widget get view => _YouTubeView(_page);

  Future<void> _preparePage() async {
    if (_page.platform case final AndroidWebViewController android) {
      await android.setMediaPlaybackRequiresUserGesture(false);
    }
    await _page.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _page.setBackgroundColor(Colors.black);
    await _page.addJavaScriptChannel('App', onMessageReceived: _hear);
    await _page.setNavigationDelegate(
      NavigationDelegate(
        // Links, such as "Watch on YouTube", don't open yet. The real app must
        // open them in the browser.
        onNavigationRequest: (request) =>
            !request.isMainFrame ||
                request.url == '$_app' ||
                request.url == _nothing
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
      ),
    );
  }

  static const _nothing = 'about:blank';

  @override
  Future<void> open(Uri address, {required Duration start}) async {
    _playback.value = Playback(position: start, isPlaying: true);
    final id = address.queryParameters['v'] ?? '';
    if (!RegExp(r'^[\w-]{11}$').hasMatch(id)) {
      return _stopFor('This is not a YouTube video');
    }
    _patience?.cancel();
    _patience = Timer(
      const Duration(seconds: 20),
      () => _stopFor("YouTube doesn't answer"),
    );
    await _pageReady;
    await _page.loadHtmlString(_html(id, start), baseUrl: '$_app');
  }

  void _stopFor(String problem) {
    _patience?.cancel();
    final Playback(:position, :duration) = _playback.value;
    _playback.value = Playback(
      position: position,
      duration: duration,
      problem: problem,
    );
  }

  void _hear(JavaScriptMessage message) {
    switch (jsonDecode(message.message)) {
      case ['ready']:
        _patience?.cancel();
        unawaited(setSpeed(_speed));
      case ['at', final num position, final num duration, final bool isPlaying]:
        _playback.value = Playback(
          position: _seconds(position),
          duration: duration > 0 ? _seconds(duration) : null,
          isPlaying: isPlaying,
        );
      case ['error', final int code]:
        _stopFor(switch (code) {
          // YouTube gives the same answer for both.
          100 ||
          101 ||
          150 => 'It was removed, or its owner allows it only on YouTube',
          _ => 'YouTube error $code',
        });
      case ['offline']:
        _stopFor("Can't reach YouTube");
    }
  }

  static Duration _seconds(num value) =>
      Duration(milliseconds: (value * 1000).round());

  Future<void> _call(String command) =>
      _page.runJavaScript('window.player?.$command');

  @override
  Future<void> play() => _call('playVideo?.()');

  @override
  Future<void> pause() => _call('pauseVideo?.()');

  @override
  Future<void> seek(Duration position) =>
      _call('seekTo?.(${position.inMilliseconds / 1000}, true)');

  @override
  Future<void> setSpeed(double speed) {
    _speed = speed;
    return _call('setPlaybackRate?.($speed)');
  }

  @override
  Future<void> setQuality(int? height) async {}

  @override
  Future<bool> openSmallWindow() async => false;

  @override
  Future<void> dispose() async {
    _patience?.cancel();
    _lifecycle.dispose();
    // Flutter's web view can play on after its screen has gone.
    await _page.loadRequest(Uri.parse(_nothing));
  }

  static String _html(String id, Duration start) =>
      '''
<!doctype html>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
  html, body { margin: 0; height: 100%; background: #000; overflow: hidden }
  #video { position: absolute; width: 100%; height: 100%; border: 0 }
</style>
<div id="video"></div>
<script>
  const tell = (...message) => App.postMessage(JSON.stringify(message));
  let clock;
  function onYouTubeIframeAPIReady() {
    // While it waits for the internet, YouTube says 3 instead of 1.
    const report = () => tell('at', player.getCurrentTime() || 0,
      player.getDuration() || 0, [1, 3].includes(player.getPlayerState()));
    window.player = new YT.Player('video', {
      host: 'https://www.youtube-nocookie.com',
      videoId: '$id',
      playerVars: {
        autoplay: 1, start: ${start.inSeconds}, playsinline: 1, rel: 0,
        origin: location.origin,
      },
      events: {
        onReady: () => tell('ready'),
        onStateChange: ({ data }) => {
          clearInterval(clock);
          if (data === 1) clock = setInterval(report, 250);
          report();
        },
        onError: ({ data }) => tell('error', data),
      },
    });
  }
</script>
<script src="https://www.youtube.com/iframe_api" onerror="tell('offline')"></script>
''';
}

/// YouTube's player with its own full-screen button. iPhones do the rest by
/// themselves, but Android hands over a view for the app to show.
class _YouTubeView extends StatefulWidget {
  const _YouTubeView(this.page);

  final WebViewController page;

  @override
  State<_YouTubeView> createState() => _YouTubeViewState();
}

class _YouTubeViewState extends State<_YouTubeView> {
  Route<void>? _fullScreen;

  @override
  void initState() {
    super.initState();
    if (widget.page.platform case final AndroidWebViewController android) {
      unawaited(
        android.setCustomWidgetCallbacks(
          onShowCustomWidget: _openFullScreen,
          onHideCustomWidget: _closeFullScreen,
        ),
      );
    }
  }

  void _openFullScreen(Widget video, VoidCallback leave) {
    if (!mounted) return leave();
    unawaited(
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    final route = _fullScreen = PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => PopScope(
        canPop: false,
        // YouTube answers by calling _closeFullScreen.
        onPopInvokedWithResult: (_, _) => leave(),
        child: ColoredBox(color: Colors.black, child: video),
      ),
    );
    unawaited(Navigator.of(context).push(route));
  }

  void _closeFullScreen() {
    final route = _fullScreen;
    if (route == null) return;
    _fullScreen = null;
    route.navigator?.removeRoute(route);
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: widget.page);
}
