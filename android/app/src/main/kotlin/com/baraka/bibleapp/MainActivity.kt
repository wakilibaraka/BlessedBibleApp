package com.baraka.bibleapp

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

// AudioServiceActivity (not FlutterActivity) is what lets the chapter audio
// keep playing with lock-screen and notification controls while the app is in
// the background.
class MainActivity : AudioServiceActivity() {
  private var speech: TextToSpeech? = null
  private var speechReady: Boolean? = null
  private data class Reading(val id: String, val text: String, val result: MethodChannel.Result,
                             val token: String = UUID.randomUUID().toString())
  private var reading: Reading? = null
  private var destroyed = false

  // Do not name this finish(): it collides with Activity.finish() and closes the screen.
  private fun finishReading(error: Boolean = false) {
    val current = reading ?: return
    reading = null
    if (error) current.result.error("speech_unavailable", null, null)
    else current.result.success(null)
  }

  private fun speak() {
    val current = reading ?: return
    val engine = speech ?: return
    if (speechReady != true || engine.setLanguage(Locale.ENGLISH) < 0) {
      finishReading(error = true)
      return
    }
    var start = 0
    val limit = TextToSpeech.getMaxSpeechInputLength()
    while (start < current.text.length) {
      var end = minOf(start + limit, current.text.length)
      if (end < current.text.length) {
        val space = current.text.lastIndexOf(' ', end - 1)
        if (space > start) end = space + 1
        if (Character.isHighSurrogate(current.text[end - 1])) end--
      }
      val token = if (end == current.text.length) current.token else "${current.token}:$start"
      if (engine.speak(current.text.substring(start, end), TextToSpeech.QUEUE_ADD, Bundle(), token)
          == TextToSpeech.ERROR) {
        engine.stop()
        finishReading(error = true)
        return
      }
      start = end
    }
  }

  override fun onDestroy() {
    destroyed = true
    finishReading()
    speech?.shutdown()
    speech = null
    super.onDestroy()
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "blessed/commentary_speech")
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "stop" -> {
            if (reading?.id == call.arguments as? String) {
              speech?.stop()
              finishReading()
            }
            result.success(null)
          }
          "speak" -> {
            val id = call.argument<String>("id")
            val text = call.argument<String>("text")
            if (id == null || text.isNullOrBlank()) {
              result.error("invalid_text", null, null)
              return@setMethodCallHandler
            }
            speech?.stop()
            finishReading()
            reading = Reading(id, text, result)
            if (speech == null) {
              speech = TextToSpeech(this) { status -> runOnUiThread {
                if (!destroyed) {
                  speechReady = status == TextToSpeech.SUCCESS
                  speak()
                }
              } }
              speech?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String) {}
                override fun onDone(id: String) = runOnUiThread {
                  if (reading?.token == id) finishReading()
                }
                @Deprecated("Android's required abstract callback")
                override fun onError(id: String) = runOnUiThread {
                  val token = reading?.token
                  if (token != null && (id == token || id.startsWith("$token:"))) {
                    speech?.stop()
                    finishReading(error = true)
                  }
                }
              })
            } else if (speechReady != null) speak()
          }
          else -> result.notImplemented()
        }
      }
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
