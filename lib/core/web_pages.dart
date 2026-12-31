import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// What the web pages inside the app need that Flutter's web view can't do. The
/// native parts are `WebPagesPlugin.kt` and `AppDelegate.swift`.
class WebPages {
  static const _native = MethodChannel('wb_academy/web_pages');

  /// Gives the pages of [site] a [cookie], exactly as the server wrote it.
  ///
  /// Flutter's own way changes the characters in it on Android, and the server
  /// can't read it then.
  Future<void> setCookie(Uri site, String cookie) =>
      _native.invokeMethod('setCookie', {'url': site.origin, 'cookie': cookie});

  /// Deletes everything that pages kept on this phone.
  Future<void> clear() async {
    try {
      await _native.invokeMethod<void>('clear');
    } on PlatformException {
      // An Android phone without a web view, which has kept nothing.
    }
  }

  /// Makes a web view in which videos play in their place.
  WebViewController newView() => WebViewController.fromPlatformCreationParams(
    WebViewPlatform.instance is WebKitWebViewPlatform
        // An iPhone otherwise plays every one in full screen.
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true)
        : const PlatformWebViewControllerCreationParams(),
  );

  /// Has each page that [view] opens run [script] before its own ones. Answers
  /// false if the web view is too old for that, which only Android's can be.
  Future<bool> addScript(WebViewController view, String script) async =>
      await _native.invokeMethod<bool>('addScript', {
        'webView': switch (view.platform) {
          final AndroidWebViewController android => android.webViewIdentifier,
          final WebKitWebViewController iPhone => iPhone.webViewIdentifier,
          _ => 0,
        },
        'script': script,
      }) ??
      false;
}
