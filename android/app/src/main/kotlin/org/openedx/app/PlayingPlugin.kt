package org.openedx.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.view.WindowManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * What the phone should do while a video of our own plays, and Flutter's player
 * doesn't ask of it. lib/video/playing_phone.dart calls it.
 */
class PlayingPlugin : BroadcastReceiver(), FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private var screen: ActivityPluginBinding? = null
    private var isPlaying = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "wb_academy/playing")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        setPlaying(false)
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        screen = binding
        keepScreenOn()
    }

    override fun onDetachedFromActivity() {
        screen = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setPlaying" -> {
                setPlaying(call.arguments as Boolean)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun setPlaying(isPlaying: Boolean) {
        if (isPlaying == this.isPlaying) return
        this.isPlaying = isPlaying
        keepScreenOn()
        if (isPlaying) {
            ContextCompat.registerReceiver(
                context,
                this,
                IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY),
                ContextCompat.RECEIVER_NOT_EXPORTED,
            )
        } else {
            context.unregisterReceiver(this)
        }
    }

    private fun keepScreenOn() {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        screen?.activity?.window?.run { if (isPlaying) addFlags(flag) else clearFlags(flag) }
    }

    /** The headphones came out, and the sound would go on through the speaker. */
    override fun onReceive(context: Context, intent: Intent) = channel.invokeMethod("unplugged", null)
}
