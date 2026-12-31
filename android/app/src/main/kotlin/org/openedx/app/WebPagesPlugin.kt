package org.openedx.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.webkit.CookieManager
import android.webkit.MimeTypeMap
import android.webkit.WebStorage
import android.webkit.WebView
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * What the web pages inside the app need that Flutter's web view can't do. Its
 * iPhone twin is in AppDelegate.swift, and lib/core/web_pages.dart calls both.
 */
class WebPagesPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {
    private lateinit var binding: FlutterPlugin.FlutterPluginBinding
    private lateinit var channel: MethodChannel
    private var screen: ActivityPluginBinding? = null

    /** Who waits for the files that the learner is choosing. */
    private var waiting: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        this.binding = binding
        channel = MethodChannel(binding.binaryMessenger, "wb_academy/web_pages")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        screen = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        screen?.removeActivityResultListener(this)
        screen = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "addScript" -> result.success(
                addScript(call.argument<Number>("webView")!!.toLong(), call.argument("script")!!)
            )
            "setCookie" -> setCookie(call.argument("url")!!, call.argument("cookie")!!, result)
            "chooseFiles" -> chooseFiles(call.argument("types")!!, call.argument("several")!!, result)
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

    /**
     * Opens the phone's own file picker, and answers with the addresses of what
     * the learner chose. The page reads the files from there: a copy of a long
     * video could fill the phone.
     *
     * A page names the [types] it takes as `image/png` or as `.pdf`.
     */
    private fun chooseFiles(types: List<String>, several: Boolean, result: MethodChannel.Result) {
        val activity = screen?.activity ?: return result.success(emptyList<String>())
        waiting?.success(emptyList<String>())
        waiting = result
        val known = MimeTypeMap.getSingleton()
        val accepted = types.flatMap { it.split(',') }.map { it.trim() }.filter { it.isNotEmpty() }
            .map { if ('/' in it) it else known.getMimeTypeFromExtension(it.removePrefix(".")) }
        val picker = Intent(Intent.ACTION_GET_CONTENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, several)
        // If this phone doesn't know one of them, the learner can see every file.
        if (accepted.isNotEmpty() && null !in accepted) {
            picker.putExtra(Intent.EXTRA_MIME_TYPES, accepted.distinct().toTypedArray())
        }
        try {
            activity.startActivityForResult(picker, CHOOSE_FILES)
        } catch (_: ActivityNotFoundException) {
            answerWithFiles(null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != CHOOSE_FILES) return false
        answerWithFiles(data.takeIf { resultCode == Activity.RESULT_OK })
        return true
    }

    private fun answerWithFiles(data: Intent?) {
        // One file can come in either place, several only in the first.
        val files = data?.clipData?.let { all -> List(all.itemCount) { all.getItemAt(it).uri } }
            ?: listOfNotNull(data?.data)
        waiting?.success(files.map { it.toString() })
        waiting = null
    }

    private companion object {
        const val CHOOSE_FILES = 4207
    }
}
