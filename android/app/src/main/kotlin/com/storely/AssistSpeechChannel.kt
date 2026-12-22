package com.storely

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * Reads short Assist lines aloud with the voice installed on this phone.
 * "speak" answers when the speech ends: true when it was spoken, false when
 * this phone has no voice for the language, null when it was stopped.
 */
internal class AssistSpeechChannel(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "storely/assist/speech")
    private val main = Handler(Looper.getMainLooper())
    private val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val sound = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val focus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(sound)
            .setOnAudioFocusChangeListener({ change ->
                if (change == AudioManager.AUDIOFOCUS_LOSS ||
                    change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) stop()
            }, main)
            .build()
    } else null

    private var engine: TextToSpeech? = null
    private var ready = false
    private var serial = 0
    private var pending: MethodChannel.Result? = null
    private var waiting: (() -> Unit)? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> speak(
                    call.argument<String>("text").orEmpty(),
                    call.argument<String>("language") ?: "en",
                    result,
                )
                "silent" -> result.success(silent())
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun silent() = manager.getStreamVolume(AudioManager.STREAM_MUSIC) == 0

    private fun speak(text: String, language: String, result: MethodChannel.Result) {
        stop()
        if (text.isBlank()) return result.success(false)
        pending = result
        val say = { start(text, language) }
        if (ready) return say()
        waiting = say
        if (engine != null) return
        engine = TextToSpeech(context.applicationContext) { status ->
            main.post {
                val next = waiting
                waiting = null
                if (status == TextToSpeech.SUCCESS && engine != null) {
                    ready = true
                    listen()
                    next?.invoke()
                } else {
                    engine?.shutdown()
                    engine = null
                    finish(false)
                }
            }
        }
    }

    private fun listen() {
        engine?.setAudioAttributes(sound)
        engine?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) = Unit
            override fun onDone(id: String?) = ended(id, true)
            @Deprecated("Deprecated in Java")
            override fun onError(id: String?) = ended(id, false)
            override fun onError(id: String?, code: Int) = ended(id, false)
            private fun ended(id: String?, spoken: Boolean) {
                main.post { if (id == serial.toString()) finish(spoken) }
            }
        })
    }

    private fun start(text: String, language: String) {
        val voice = engine ?: return finish(false)
        val india = Locale.Builder().setLanguage(language).setRegion("IN").build()
        if (voice.setLanguage(india) < TextToSpeech.LANG_AVAILABLE) return finish(false)
        // Offer the phone's own slider. The merchant decides whether to raise it.
        if (silent()) runCatching {
            manager.adjustStreamVolume(AudioManager.STREAM_MUSIC,
                AudioManager.ADJUST_SAME, AudioManager.FLAG_SHOW_UI)
        }
        if (focus != null) manager.requestAudioFocus(focus)
        val line = text.take(TextToSpeech.getMaxSpeechInputLength() - 1)
        if (voice.speak(line, TextToSpeech.QUEUE_FLUSH, null, (++serial).toString()) !=
            TextToSpeech.SUCCESS) finish(false)
    }

    private fun finish(spoken: Boolean?) {
        if (focus != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.abandonAudioFocusRequest(focus)
        }
        pending?.success(spoken)
        pending = null
    }

    fun stop() {
        waiting = null
        serial++
        if (ready) engine?.stop()
        finish(null)
    }

    fun dispose() {
        stop()
        engine?.shutdown()
        engine = null
        ready = false
        channel.setMethodCallHandler(null)
    }
}
