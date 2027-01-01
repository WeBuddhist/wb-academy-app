import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// How a page loads.
enum Loads {
  /// As the lesson that it is.
  lesson,

  /// As another page, such as "Page not found". The server also answers with it
  /// if the sign-in to the website was lost.
  otherPage,

  /// By sending the learner to sign in on another site.
  signIn,

  /// Not at all, because the phone is offline.
  nothing,

  /// Slowly: it isn't there yet.
  slowly,

  /// In a web view that is too old for our script, which never says a word.
  silently,
}

/// A stand-in for the phone's web view, and for our native part next to it.
/// Tests have neither.
///
/// It shows no pages. A test sees what the app asked for, and plays the page.
/// Its messages are those of `assets/lesson_page.js`, which has tests of its
/// own.
class FakeWebView extends WebViewPlatform {
  FakeWebView._();

  /// Gives the test a web view that has seen no pages yet. `useNewPhone` does
  /// it.
  static void install() {
    final fake = _current = FakeWebView._();
    WebViewPlatform.instance = fake;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('wb_academy/web_pages'),
          fake._nativePart,
        );
  }

  /// The one of the test that runs now.
  static FakeWebView get current => _current;
  static late FakeWebView _current;

  /// The addresses that the app opened, in order. `about:blank` ends a page.
  final opened = <String>[];

  /// The script that the app gave each page to run before its own.
  final scripts = <String>[];

  /// What the app had the page do later.
  final ran = <String>[];

  /// The cookie with the learner's sign-in, as the server wrote it.
  String? cookie;

  /// How the server answers when a page is opened with this [cookie].
  Loads Function(String? cookie) loads = (cookie) =>
      cookie == null ? Loads.otherPage : Loads.lesson;

  /// Whether a page still waits for the server when the learner leaves it.
  bool isSending = false;

  /// The app's own page with a video that it opened last. Null if there is none
  /// any more.
  FakeVideo? video;

  _Controller? _page;

  /// The pages that the learner left while they waited for the server.
  final _left = <_Controller>[];

  /// The script in the page tells the app something.
  void say(Map<String, Object?> message) => _page!.say(message);

  /// The server accepted that the learner completed the block called [id].
  void complete(String id) => say({'type': 'completed', 'block': id});

  /// The same, for the page that the learner left last.
  void completeLate(String id) => _left.removeLast()
    ..say({'type': 'completed', 'block': id})
    ..say({'type': 'left'});

  /// The learner presses a link to [address]. Returns whether it opens in the
  /// same place, instead of the page.
  Future<bool> press(String address, {bool inFrame = false}) =>
      _page!.press(address, inFrame: inFrame);

  /// The learner fills in something on the page.
  void fillIn() => say({'type': 'answers', 'are': 'unsent'});

  /// They submit it. Now it is on its way to the server.
  void submit() => say({'type': 'answers', 'are': 'sending'});

  /// It gets there. That is also how the page begins.
  void arrive() => say({'type': 'answers', 'are': 'safe'});

  /// It doesn't get there. Without [isToldByApp], the page itself says so.
  void lose({bool isOffline = true, bool isToldByApp = true}) {
    if (isToldByApp) say({'type': 'failed', 'isOffline': isOffline});
    fillIn();
  }

  /// The page says [message], such as why a vote doesn't count. Done when it can
  /// go on.
  Future<void> alert(String message) =>
      _page!.alert!(JavaScriptAlertDialogRequest(message: message, url: ''));

  /// The page opens a window that asks [question]. Answers whether the learner
  /// agrees.
  Future<bool> confirm(String question) => _page!.confirm!(
    JavaScriptConfirmDialogRequest(message: question, url: ''),
  );

  /// An iPhone takes the memory of a page away, such as while someone uses
  /// other apps.
  void crash() => _page!.crash();

  void _open(_Controller page, String address) {
    opened.add(address);
    if (address == 'about:blank') {
      if (video?._page == page) video = null;
      return;
    }
    _page = page;
    // The page takes a moment, as a real one does.
    scheduleMicrotask(() async {
      switch (loads(cookie)) {
        case Loads.lesson:
          say({'type': 'page', 'isLesson': true});
        case Loads.otherPage:
          say({'type': 'page', 'isLesson': false});
        case Loads.signIn:
          // An Android phone says this of a page that it never began to load.
          page.navigation!.finish!(address);
          await press('https://sign-in.example.org/');
        case Loads.nothing:
          page.navigation!.fail!(
            const WebResourceError(
              errorCode: -1009,
              description: 'The Internet connection appears to be offline.',
              isForMainFrame: true,
            ),
          );
        case Loads.silently:
          page.navigation!.finish!(address);
        case Loads.slowly:
      }
    });
  }

  Future<Object?> _nativePart(MethodCall call) async {
    final arguments = call.arguments as Map?;
    switch (call.method) {
      case 'addScript':
        scripts.add(arguments!['script'] as String);
        return true;
      case 'setCookie':
        cookie = arguments!['cookie'] as String;
        return null;
      case 'clear':
        cookie = null;
        return null;
    }
    throw MissingPluginException(call.method);
  }

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => defaultTargetPlatform == TargetPlatform.android
      ? _AndroidController(params, this)
      : _Controller(params, this);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _NavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _Widget(params);
}

/// The app's own page with YouTube's player in it. A test plays the video. The
/// messages are those of `assets/video_page.js`, which has tests of its own.
class FakeVideo {
  FakeVideo._(this._page, this.html, this.address);

  final _Controller _page;
  final String html;

  /// Where the page says it is. YouTube reads from it which app this is.
  final String? address;

  late final Map<String, Object?> _wanted = jsonDecode(
    RegExp(r'const wanted = (\{.*?\});').firstMatch(html)![1]!,
  ) as Map<String, Object?>;

  /// The name of the video on YouTube.
  String get id => _wanted['id']! as String;

  /// Where it begins, in seconds.
  num get start => _wanted['start']! as num;

  /// Whether it starts by itself.
  bool get plays => _wanted['plays']! as bool;

  /// The language of YouTube's buttons.
  String get language => _wanted['language']! as String;

  /// What the app had the player do, such as `seek(12.5)`.
  final did = <String>[];

  num _length = 100;
  num _at = 0;

  /// The video plays, and is [at] so many seconds of its [length].
  void play(num at, {num? length}) =>
      _say('playing', at: at, length: length ?? _length);

  void pause() => _say('paused', at: _at, length: _length);

  /// The internet is too slow for it.
  void wait() => _say('waiting', at: _at, length: _length);
  void end() => _say('ended', at: _length, length: _length);

  void _say(String doing, {required num at, required num length}) {
    _at = at;
    _length = length;
    _page.say({
      'type': 'playback',
      'is': doing,
      'position': at,
      'duration': length,
    });
  }

  /// YouTube's player is there, with its own sign that the video loads.
  void arrive() => _page.say({'type': 'ready'});

  /// The learner presses a link, as in [FakeWebView.press].
  Future<bool> press(String address, {bool inFrame = false}) =>
      _page.press(address, inFrame: inFrame);

  /// As in [FakeWebView.crash].
  void crash() => _page.crash();

  /// The learner presses the button for full screen. An iPhone does the rest by
  /// itself, and Android leaves it to the app.
  void fillScreen({bool isUpright = false}) {
    _page.say({'type': 'shape', 'isUpright': isUpright});
    (_page as _AndroidController).show!(
      const ColoredBox(
        key: fullScreen,
        color: Color(0xFF000000),
        child: SizedBox.expand(),
      ),
      leaveFullScreen,
    );
  }

  /// They press it again, or the app has the player do the same.
  void leaveFullScreen() => (_page as _AndroidController).hide!();

  /// What the player shows in full screen.
  static const fullScreen = Key('full screen');

  /// The video doesn't play. [why] is `offline`, `notAllowed` or `other`.
  void fail(String why) => _page.say({'type': 'failed', 'why': why});
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params, this._fake) : super.implementation();

  final FakeWebView _fake;
  void Function(JavaScriptMessage)? hear;
  _NavigationDelegate? navigation;
  Future<void> Function(JavaScriptAlertDialogRequest)? alert;
  Future<bool> Function(JavaScriptConfirmDialogRequest)? confirm;

  @override
  Future<void> setOnJavaScriptAlertDialog(
    Future<void> Function(JavaScriptAlertDialogRequest) onAlert,
  ) async => alert = onAlert;

  @override
  Future<void> setOnJavaScriptConfirmDialog(
    Future<bool> Function(JavaScriptConfirmDialogRequest) onConfirm,
  ) async => confirm = onConfirm;

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async =>
      hear = params.onMessageReceived;

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      _fake._open(this, '${params.uri}');

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async =>
      _fake.video = FakeVideo._(this, html, baseUrl);

  void crash() => navigation!.fail!(
    const WebResourceError(
      errorCode: 2,
      description: 'The web content process was terminated.',
      errorType: WebResourceErrorType.webContentProcessTerminated,
      isForMainFrame: true,
    ),
  );

  void say(Map<String, Object?> message) =>
      hear!(JavaScriptMessage(message: jsonEncode(message)));

  Future<bool> press(String address, {required bool inFrame}) async =>
      await navigation!.decide!(
        NavigationRequest(url: address, isMainFrame: !inFrame),
      ) ==
      NavigationDecision.navigate;

  @override
  Future<void> runJavaScript(String javaScript) async {
    if (javaScript.startsWith('wbVideo.')) {
      _fake.video?.did.add(javaScript.substring('wbVideo.'.length));
      return;
    }
    if (javaScript != 'wbLesson.leave()') {
      _fake.ran.add(javaScript);
    } else if (_fake.isSending) {
      _fake._left.add(this);
    } else {
      say({'type': 'left'});
    }
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async =>
      _fake.loads(_fake.cookie) == Loads.silently ? '"undefined"' : false;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async => navigation = handler as _NavigationDelegate;
}

/// What only Android's can do.
class _AndroidController extends _Controller
    implements AndroidWebViewController {
  _AndroidController(super.params, super._fake);

  void Function(Widget, void Function())? show;
  void Function()? hide;

  @override
  int get webViewIdentifier => 1;

  @override
  Future<void> setCustomWidgetCallbacks({
    required void Function(Widget, void Function())? onShowCustomWidget,
    required void Function()? onHideCustomWidget,
  }) async {
    show = onShowCustomWidget;
    hide = onHideCustomWidget;
  }

  @override
  Future<void> setMediaPlaybackRequiresUserGesture(bool require) async {}

  @override
  Future<void> setOnShowFileSelector(
    Future<List<String>> Function(FileSelectorParams)? onShowFileSelector,
  ) async {}

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _NavigationDelegate extends PlatformNavigationDelegate {
  _NavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? decide;
  PageEventCallback? finish;
  WebResourceErrorCallback? fail;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async => decide = onNavigationRequest;

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async =>
      finish = onPageFinished;

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async => fail = onWebResourceError;
}

class _Widget extends PlatformWebViewWidget {
  _Widget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
