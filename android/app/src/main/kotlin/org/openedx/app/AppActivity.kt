package org.openedx.app

import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Has the same full name as the native app's first screen. Home-screen icons
 * point to that name, and older Android versions remove them if it changes.
 */
class AppActivity : FlutterActivity() {
    private val smallWindow = SmallWindowPlugin()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(LessonPagePlugin())
        flutterEngine.plugins.add(smallWindow)
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        smallWindow.onOpened(isInPictureInPictureMode)
    }
}
