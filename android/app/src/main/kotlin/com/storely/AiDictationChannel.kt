package com.storely

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Turns one spoken question into text with the phone's own speech service.
 * "listen" answers with the words heard. Partial words arrive as "words".
 * Storely never receives or stores the sound here.
 */
internal class AiDictationChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "storely/ai/dictation")
    private var recognizer: SpeechRecognizer? = null
    private var pending: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(available())
                "listen" -> listen(call.argument<String>("language") ?: "en-IN", result)
                "finish" -> {
                    // The words heard so far still arrive through onResults.
                    recognizer?.stopListening()
                    result.success(null)
                }
                "cancel" -> {
                    cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Needs a speech service, and a build that may ask for the microphone. */
    private fun available() = try {
        SpeechRecognizer.isRecognitionAvailable(activity) &&
            activity.packageManager
                .getPackageInfo(activity.packageName, PackageManager.GET_PERMISSIONS)
                .requestedPermissions
                ?.contains(android.Manifest.permission.RECORD_AUDIO) == true
    } catch (_: Exception) {
        false
    }

    private fun listen(language: String, result: MethodChannel.Result) {
        cancel()
        pending = result
        try {
            val service = SpeechRecognizer.createSpeechRecognizer(activity)
            recognizer = service
            service.setRecognitionListener(Listener(service))
            service.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
                .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1))
        } catch (_: Exception) {
            fail("unavailable")
        }
    }

    private inner class Listener(private val service: SpeechRecognizer) : RecognitionListener {
        private fun words(results: Bundle?) = results
            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull().orEmpty()

        override fun onPartialResults(results: Bundle?) {
            if (recognizer === service) channel.invokeMethod("words", words(results))
        }

        override fun onResults(results: Bundle?) {
            if (recognizer !== service) return
            val text = words(results)
            if (text.isBlank()) return fail("no_speech")
            val answer = pending
            close()
            answer?.success(text)
        }

        override fun onError(error: Int) {
            if (recognizer !== service) return
            fail(when (error) {
                SpeechRecognizer.ERROR_NO_MATCH,
                SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "no_speech"
                SpeechRecognizer.ERROR_NETWORK,
                SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "network"
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission"
                12, 13 -> "language" // Language not supported, or not downloaded.
                else -> "unavailable"
            })
        }

        override fun onReadyForSpeech(params: Bundle?) = Unit
        override fun onBeginningOfSpeech() = Unit
        override fun onRmsChanged(rms: Float) = Unit
        override fun onBufferReceived(buffer: ByteArray?) = Unit
        override fun onEndOfSpeech() = Unit
        override fun onEvent(type: Int, params: Bundle?) = Unit
    }

    private fun close() {
        val service = recognizer
        recognizer = null
        pending = null
        runCatching { service?.destroy() }
    }

    private fun fail(code: String) {
        val answer = pending
        close()
        answer?.error(code, "Speech recognition ended", null)
    }

    /** Ends listening and forgets what was heard. */
    fun cancel() = fail("cancelled")

    fun dispose() {
        cancel()
        channel.setMethodCallHandler(null)
    }
}
