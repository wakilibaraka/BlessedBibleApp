package com.baraka.bibleapp

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

// AudioServiceActivity (not FlutterActivity) is what lets the chapter audio
// keep playing with lock-screen and notification controls while the app is in
// the background.
class MainActivity : AudioServiceActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.baraka.bibleapp/timezone")
      .setMethodCallHandler { call, result ->
        if (call.method == "getLocalTimezone") {
          result.success(TimeZone.getDefault().id)
        } else {
          result.notImplemented()
        }
      }
  }
}
