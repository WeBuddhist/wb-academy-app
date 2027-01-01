import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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

  /// Whether pages only follow the text size of the phone if the app says so.
  /// Android's do it by themselves.
  bool get needTextSize => defaultTargetPlatform == TargetPlatform.iOS;

  /// Makes a web view in which videos play in their place, and pages can ask for
  /// files. A page that the learner left can still send what they did.
  WebViewController newView() {
    final view = WebViewController.fromPlatformCreationParams(
      WebViewPlatform.instance is WebKitWebViewPlatform
          // An iPhone otherwise plays every one in full screen.
          ? WebKitWebViewControllerCreationParams(
              allowsInlineMediaPlayback: true,
            )
          : const PlatformWebViewControllerCreationParams(),
    );
    switch (view.platform) {
      // An iPhone's lets the learner choose files by itself.
      case final AndroidWebViewController android:
        unawaited(android.setOnShowFileSelector(_chooseFiles));
      // Android's runs on by itself when nobody sees it.
      case final WebKitWebViewController iPhone:
        unawaited(
          _native.invokeMethod<void>('keepRunning', {
            'webView': iPhone.webViewIdentifier,
          }),
        );
    }
    return view;
  }

  /// Makes a web view for a page with a video, which plays in its place and may
  /// start by itself.
  ///
  /// Android's leaves full screen to the app. It calls [onFullScreen] with what to
  /// show then, and with what ends it, and [onFullScreenEnd] when it is over.
  WebViewController newVideoView({
    required void Function(Widget video, VoidCallback end) onFullScreen,
    required VoidCallback onFullScreenEnd,
  }) {
    final view = WebViewController.fromPlatformCreationParams(
      WebViewPlatform.instance is WebKitWebViewPlatform
          ? WebKitWebViewControllerCreationParams(
              allowsInlineMediaPlayback: true,
              mediaTypesRequiringUserAction: const {},
            )
          : const PlatformWebViewControllerCreationParams(),
    );
    if (view.platform case final AndroidWebViewController android) {
      unawaited(android.setMediaPlaybackRequiresUserGesture(false));
      unawaited(
        android.setCustomWidgetCallbacks(
          onShowCustomWidget: onFullScreen,
          onHideCustomWidget: onFullScreenEnd,
        ),
      );
    }
    return view;
  }

  /// Lets the learner choose files for a page. Answers with their addresses, or
  /// with none if the learner changed their mind.
  Future<List<String>> _chooseFiles(FileSelectorParams wanted) async {
    try {
      return await _native.invokeListMethod<String>('chooseFiles', {
            'types': wanted.acceptTypes,
            'several': wanted.mode == FileSelectorMode.openMultiple,
          }) ??
          const [];
    } on PlatformException {
      // Without an answer, the page's button would never work again.
      return const [];
    }
  }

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
