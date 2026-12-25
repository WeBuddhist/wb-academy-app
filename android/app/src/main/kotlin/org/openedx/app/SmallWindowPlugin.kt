package org.openedx.app

import android.app.Activity
import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.os.Build
import android.util.Rational
import android.view.WindowManager
import androidx.annotation.RequiresApi
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * The small window (picture-in-picture) that Flutter's video player lacks.
 * Android puts the whole app in it, so the app draws only the video meanwhile.
 *
 * Part of the video trial, see docs/trials/video.md. The iOS twin is in
 * AppDelegate.swift.
 */
class SmallWindowPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler,
    PluginRegistry.UserLeaveHintListener {
    private lateinit var channel: MethodChannel
    private var binding: ActivityPluginBinding? = null
    private val activity: Activity? get() = binding?.activity
    private var isPlaying = false
    private var shape = Rational(16, 9)

    private val button = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            channel.invokeMethod("play", !isPlaying)
        }
    }

    override fun onAttachedToEngine(engine: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(engine.binaryMessenger, "wb_academy/small_window")
        channel.setMethodCallHandler(this)
        ContextCompat.registerReceiver(
            engine.applicationContext, button, IntentFilter(BUTTON),
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
    }

    override fun onDetachedFromEngine(engine: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        engine.applicationContext.unregisterReceiver(button)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "prepare" -> {
                // Android refuses shapes outside 1:2.39 to 2.39:1.
                val ratio = call.argument<Double>("aspectRatio")!!.coerceIn(0.42, 2.39)
                shape = Rational((ratio * 1000).toInt(), 1000)
                setPlaying(call.argument("isPlaying")!!)
                result.success(true)
            }
            "open" -> result.success(open())
            "close" -> {
                setPlaying(false)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** While a video plays, the screen stays on and leaving the app opens the window. */
    private fun setPlaying(isPlaying: Boolean) {
        this.isPlaying = isPlaying
        val screenOn = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (isPlaying) activity?.window?.addFlags(screenOn)
        else activity?.window?.clearFlags(screenOn)
        if (hasSmallWindow() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            activity?.setPictureInPictureParams(params())
        }
    }

    private fun hasSmallWindow() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        activity?.packageManager?.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE) == true

    private fun open(): Boolean {
        if (!hasSmallWindow() || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        // Android refuses if the learner turned the window off for this app.
        return runCatching { activity!!.enterPictureInPictureMode(params()) }.getOrDefault(false)
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun params(): PictureInPictureParams {
        val context = activity!!
        val pressed = PendingIntent.getBroadcast(
            context, 0, Intent(BUTTON).setPackage(context.packageName), PendingIntent.FLAG_IMMUTABLE
        )
        val name = if (isPlaying) "Pause" else "Play"
        val icon = if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val params = PictureInPictureParams.Builder()
            .setAspectRatio(shape)
            .setActions(listOf(RemoteAction(Icon.createWithResource(context, icon), name, name, pressed)))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) params.setAutoEnterEnabled(isPlaying)
        return params.build()
    }

    /** Android 8 to 11 can't open the window by themselves when the learner leaves. */
    override fun onUserLeaveHint() {
        if (isPlaying && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) open()
    }

    /** Comes from AppActivity, because Flutter doesn't tell plugins. */
    fun onOpened(isOpen: Boolean) = channel.invokeMethod("opened", isOpen)

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addOnUserLeaveHintListener(this)
    }

    override fun onDetachedFromActivity() {
        binding?.removeOnUserLeaveHintListener(this)
        binding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    private companion object {
        const val BUTTON = "org.openedx.app.SMALL_WINDOW_BUTTON"
    }
}
