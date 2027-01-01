import Flutter
import UIKit
import WebKit
import webview_flutter_wkwebview

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WebPagesPlugin") {
      WebPagesPlugin.register(with: registrar)
    }
  }
}

/// What the web pages inside the app need that Flutter's web view can't do. Its
/// Android twin is WebPagesPlugin.kt, and lib/core/web_pages.dart calls both.
class WebPagesPlugin: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "wb_academy/web_pages", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(WebPagesPlugin(registrar: registrar), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "addScript":
      guard let id = arguments["webView"] as? Int64, let script = arguments["script"] as? String
      else { return result(FlutterMethodNotImplemented) }
      result(addScript(script, toWebView: id))
    case "keepRunning":
      guard let id = arguments["webView"] as? Int64 else {
        return result(FlutterMethodNotImplemented)
      }
      keepRunning(webView: id)
      result(nil)
    case "setCookie":
      guard let url = (arguments["url"] as? String).flatMap(URL.init),
        let cookie = arguments["cookie"] as? String
      else { return result(FlutterMethodNotImplemented) }
      setCookie(cookie, for: url, then: result)
    case "clear":
      WKWebsiteDataStore.default().removeData(
        ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast
      ) { result(nil) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Runs `script` before the page's own scripts, on every page and frame
  /// opened from now on.
  private func addScript(_ script: String, toWebView id: Int64) -> Bool {
    guard let webView = find(webView: id) else { return false }
    webView.configuration.userContentController.addUserScript(
      WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false))
    return true
  }

  /// Lets a page run on when nobody sees it. By Apple's description an iPhone may
  /// stop it otherwise, and only iOS 17 and newer can be asked not to. A simulator
  /// doesn't stop it either way.
  private func keepRunning(webView id: Int64) {
    if #available(iOS 17.0, *) {
      find(webView: id)?.configuration.preferences.inactiveSchedulingPolicy = .none
    }
  }

  private func find(webView id: Int64) -> WKWebView? {
    FWFWebViewFlutterWKWebViewExternalAPI.webView(forIdentifier: id, withPluginRegistrar: registrar)
  }

  /// Stores a cookie as the server wrote it, and answers once it is in place. A
  /// page opened before that would look signed out.
  private func setCookie(_ text: String, for url: URL, then result: @escaping FlutterResult) {
    let headers = ["Set-Cookie": text]
    guard let cookie = HTTPCookie.cookies(withResponseHeaderFields: headers, for: url).first else {
      return result(
        FlutterError(code: "refused", message: "The web view refused the cookie", details: nil))
    }
    WKWebsiteDataStore.default().httpCookieStore.setCookie(cookie) { result(nil) }
  }
}
