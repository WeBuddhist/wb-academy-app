import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// A stand-in for the phone's web view, and for our native part next to it.
///
/// It loads nothing. A test sees what the app asked for, and plays the page.
class FakeWebView extends WebViewPlatform {
  FakeWebView._();

  static FakeWebView install() {
    final fake = FakeWebView._();
    WebViewPlatform.instance = fake;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('wb_academy/lesson_page'),
          fake._nativePart,
        );
    return fake;
  }

  /// Everything the app asked for that matters to a lesson, in order.
  final calls = <String>[];

  /// The cookies the app gave the web view, as the server wrote them.
  final cookies = <String>[];

  _Controller? _controller;
  _NavigationDelegate? _navigation;

  /// The addresses the app opened.
  Iterable<String> get opened => calls
      .where((call) => call.startsWith('open http'))
      .map((call) => call.substring(5));

  /// Sends a message from the page, as the script in it does.
  void say(Map<String, Object?> message) =>
      _controller!.channel!(JavaScriptMessage(message: jsonEncode(message)));

  /// The page tries to go to [address]. Returns whether the app lets it.
  Future<bool> goTo(String address) async =>
      await _navigation!.decide!(
        NavigationRequest(url: address, isMainFrame: true),
      ) ==
      NavigationDecision.navigate;

  /// Something stops the page from loading.
  void failToLoad({required int code}) => _navigation!.fail!(
    WebResourceError(
      errorCode: code,
      description: 'Fake problem',
      isForMainFrame: true,
    ),
  );

  void showLesson() => say({'type': 'page', 'isLesson': true, 'early': true});

  void showNotFound() =>
      say({'type': 'page', 'isLesson': false, 'early': true});

  void sendRequest(
    String block, {
    String handler = 'publish_completion',
    int status = 200,
    bool completes = true,
  }) => say({
    'type': 'request',
    'block': block,
    'handler': handler,
    'status': status,
    'completes': completes,
    'repeated': false,
  });

  Future<Object?> _nativePart(MethodCall call) async {
    final arguments = call.arguments as Map;
    switch (call.method) {
      case 'addScript':
        calls.add('script');
        return true;
      case 'setCookie':
        calls.add('cookie ${arguments['url']}');
        cookies.add(arguments['cookie'] as String);
        return null;
    }
    throw MissingPluginException(call.method);
  }

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _controller = _Controller(params, this);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _navigation = _NavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _Widget(params);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params, this._fake) : super.implementation();

  final FakeWebView _fake;
  void Function(JavaScriptMessage)? channel;

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async =>
      channel = params.onMessageReceived;

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      _fake.calls.add('open ${params.uri}');

  @override
  Future<void> runJavaScript(String javaScript) async =>
      _fake.calls.add('run $javaScript');

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> setOnJavaScriptAlertDialog(
    Future<void> Function(JavaScriptAlertDialogRequest) callback,
  ) async {}

  @override
  Future<void> setOnJavaScriptConfirmDialog(
    Future<bool> Function(JavaScriptConfirmDialogRequest) callback,
  ) async {}

  @override
  Future<String?> getUserAgent() async => 'Fake web view';
}

class _NavigationDelegate extends PlatformNavigationDelegate {
  _NavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? decide;
  WebResourceErrorCallback? fail;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async => decide = onNavigationRequest;

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback onHttpError) async {}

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
