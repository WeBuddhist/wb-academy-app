import AVKit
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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LessonPagePlugin") {
      LessonPagePlugin.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SmallWindowPlugin") {
      SmallWindowPlugin.register(with: registrar)
    }
  }
}

/// What lesson pages need that Flutter's web view can't do.
///
/// Part of the lesson trial, see docs/trials/lessons.md. The Android twin is
/// LessonPagePlugin.kt.
class LessonPagePlugin: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "wb_academy/lesson_page", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(LessonPagePlugin(registrar: registrar), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "addScript":
      guard let id = arguments["webView"] as? Int64, let script = arguments["script"] as? String
      else { return result(FlutterMethodNotImplemented) }
      result(addScript(script, toWebView: id))
    case "setCookie":
      guard let url = (arguments["url"] as? String).flatMap(URL.init),
        let cookie = arguments["cookie"] as? String
      else { return result(FlutterMethodNotImplemented) }
      setCookie(cookie, for: url, then: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Runs `script` before the page's own scripts, on every page and frame
  /// opened from now on.
  private func addScript(_ script: String, toWebView id: Int64) -> Bool {
    guard
      let webView = FWFWebViewFlutterWKWebViewExternalAPI.webView(
        forIdentifier: id, withPluginRegistrar: registrar)
    else { return false }
    webView.configuration.userContentController.addUserScript(
      WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false))
    return true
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

/// The small window (picture-in-picture) that Flutter's video player lacks.
///
/// The player keeps its picture to itself, so this looks for it on the screen.
/// An update of video_player_avfoundation can break that: try it again then.
///
/// Part of the video trial, see docs/trials/video.md. The Android twin is
/// SmallWindowPlugin.kt.
class SmallWindowPlugin: NSObject, FlutterPlugin, AVPictureInPictureControllerDelegate {
  private let registrar: FlutterPluginRegistrar
  private let channel: FlutterMethodChannel
  private var window: AVPictureInPictureController?

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    channel = FlutterMethodChannel(
      name: "wb_academy/small_window", binaryMessenger: registrar.messenger())
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let plugin = SmallWindowPlugin(registrar: registrar)
    registrar.addMethodCallDelegate(plugin, channel: plugin.channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "prepare":
      guard let address = (arguments["address"] as? String).flatMap(URL.init),
        let speed = arguments["speed"] as? Double
      else { return result(FlutterMethodNotImplemented) }
      result(prepare(address, speed: Float(speed)))
    case "open":
      guard let window, window.isPictureInPicturePossible else { return result(false) }
      window.startPictureInPicture()
      result(true)
    case "close":
      close()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Returns false while the picture isn't on the screen yet.
  private func prepare(_ address: URL, speed: Float) -> Bool {
    // An iPhone simulator, for one, has no small window.
    guard AVPictureInPictureController.isPictureInPictureSupported() else { return true }
    guard let screen = registrar.viewController?.view,
      let picture = picture(of: address, in: screen)
    else { return false }
    if window?.playerLayer !== picture {
      close()
      window = AVPictureInPictureController(playerLayer: picture)
      window?.delegate = self
      window?.canStartPictureInPictureAutomaticallyFromInline = true
    }
    // Without this, the window's own play button goes back to normal speed.
    picture.player?.defaultRate = speed
    return true
  }

  private func picture(of address: URL, in view: UIView) -> AVPlayerLayer? {
    if let layer = view.layer as? AVPlayerLayer,
      (layer.player?.currentItem?.asset as? AVURLAsset)?.url == address
    {
      return layer
    }
    return view.subviews.lazy.compactMap { self.picture(of: address, in: $0) }.first
  }

  private func close() {
    guard let window else { return }
    if window.isPictureInPictureActive {
      window.stopPictureInPicture()
      channel.invokeMethod("opened", arguments: false)
    }
    window.delegate = nil
    self.window = nil
  }

  func pictureInPictureControllerDidStartPictureInPicture(_: AVPictureInPictureController) {
    channel.invokeMethod("opened", arguments: true)
  }

  func pictureInPictureControllerDidStopPictureInPicture(_: AVPictureInPictureController) {
    channel.invokeMethod("opened", arguments: false)
  }

  /// The learner went back to the app, where the lesson is still open.
  func pictureInPictureController(
    _: AVPictureInPictureController,
    restoreUserInterfaceForPictureInPictureStopWithCompletionHandler done: @escaping (Bool) -> Void
  ) {
    done(true)
  }
}
