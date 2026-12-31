package org.openedx.app

import android.webkit.CookieManager
import android.webkit.WebStorage
import android.webkit.WebView
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * What the web pages inside the app need that Flutter's web view can't do. Its
 * iPhone twin is in AppDelegate.swift, and lib/core/web_pages.dart calls both.
 */
class WebPagesPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var binding: FlutterPlugin.FlutterPluginBinding
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        this.binding = binding
        channel = MethodChannel(binding.binaryMessenger, "wb_academy/web_pages")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "addScript" -> result.success(
                addScript(call.argument<Number>("webView")!!.toLong(), call.argument("script")!!)
            )
            "setCookie" -> setCookie(call.argument("url")!!, call.argument("cookie")!!, result)
            "clear" -> {
                WebStorage.getInstance().deleteAllData()
                // Only a web view can delete the files that pages loaded.
                WebView(binding.applicationContext).run {
                    clearCache(true)
                    destroy()
                }
                CookieManager.getInstance().removeAllCookies { result.success(null) }
            }
            else -> result.notImplemented()
        }
    }

    /**
     * Runs [script] before the page's own scripts, on every page and frame
     * opened from now on. Returns false if this phone's web view is too old.
     */
    private fun addScript(webViewId: Long, script: String): Boolean {
        val webView = WebViewFlutterAndroidExternalApi.getWebView(binding, webViewId)
        if (webView == null || !WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) {
            return false
        }
        WebViewCompat.addDocumentStartJavaScript(webView, script, setOf("*"))
        return true
    }

    /**
     * Stores a cookie exactly as the server wrote it. Flutter's own way changes
     * the characters in Open edX's session cookie, which breaks it.
     */
    private fun setCookie(url: String, cookie: String, result: MethodChannel.Result) {
        CookieManager.getInstance().setCookie(url, cookie) { accepted ->
            if (accepted) result.success(null)
            else result.error("refused", "The web view refused the cookie", null)
        }
    }
}
