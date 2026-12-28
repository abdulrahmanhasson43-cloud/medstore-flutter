package com.abdulrahman.wordquest
import android.content.Context
import android.media.MediaPlayer
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.speech.tts.TextToSpeech
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
  private var tts: TextToSpeech? = null
  private var player: MediaPlayer? = null
  override fun configureFlutterEngine(engine: FlutterEngine) {
    super.configureFlutterEngine(engine)
    tts = TextToSpeech(this, this)
    MethodChannel(engine.dartExecutor.binaryMessenger, "word_adventure/native").setMethodCallHandler { call, result ->
      when (call.method) {
        "speak" -> { val text = call.argument<String>("text") ?: ""; val slow = call.argument<Boolean>("slow") ?: false
          tts?.language = Locale.US; tts?.setSpeechRate(if (slow) 0.55f else 0.9f)
          tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "wa"); result.success(true) }
        "playAsset" -> { val path = call.argument<String>("path") ?: ""
          try { player?.release(); val fd = assets.openFd("flutter_assets/$path")
            player = MediaPlayer(); player!!.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length); fd.close()
            player!!.prepare(); player!!.start(); result.success(true)
          } catch (e: Exception) { result.success(false) } }
        "playPcm" -> { val b64 = call.argument<String>("base64") ?: ""; val rate = call.argument<Int>("rate") ?: 24000
          try { val bytes = Base64.decode(b64, Base64.DEFAULT)
            val track = AudioTrack.Builder()
              .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
              .setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(rate).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
              .setBufferSizeInBytes(bytes.size).build()
            track.write(bytes, 0, bytes.size); track.play(); result.success(true)
          } catch (e: Exception) { result.success(false) } }
        "vibrate" -> { val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
          if (Build.VERSION.SDK_INT >= 26) {
            v.vibrate(VibrationEffect.createOneShot(60, VibrationEffect.DEFAULT_AMPLITUDE))
          } else {
            @Suppress("DEPRECATION")
            v.vibrate(60)
          }
          result.success(true) }
        else -> result.notImplemented()
      }
    }
  }
  override fun onInit(status: Int) { if (status == TextToSpeech.SUCCESS) tts?.language = Locale.US }
  override fun onDestroy() { tts?.shutdown(); player?.release(); super.onDestroy() }
}
