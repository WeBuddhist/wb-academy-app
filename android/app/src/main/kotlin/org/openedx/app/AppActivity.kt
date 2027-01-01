package org.openedx.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Has the same full name as the native app's first screen. Home-screen icons
 * point to that name, and older Android versions remove them if it changes.
 */
class AppActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(WebPagesPlugin())
        flutterEngine.plugins.add(PlayingPlugin())
    }
}
