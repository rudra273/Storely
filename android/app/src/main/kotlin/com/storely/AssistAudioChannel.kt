package com.storely

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** One foreground conversation, PCM S16LE mono. Never write audio to storage. */
@Suppress("DEPRECATION")
internal class AssistAudioChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
    private val requestPermission: () -> Unit,
) {
    private val channel = MethodChannel(messenger, "storely/assist/audio")
    private val main = Handler(Looper.getMainLooper())
    private val manager = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val focus = AudioManager.OnAudioFocusChangeListener {
        // A notification sound only asks others to be quieter. Calls and other apps
        // that take the audio over still end listening.
        if (it == AudioManager.AUDIOFOCUS_LOSS || it == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
            main.post { interrupt() }
        }
    }
    private var pending: MethodChannel.Result? = null
    @Volatile private var active: Stream? = null

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "permission" -> {
                        if (granted()) result.success(true)
                        else if (pending != null) result.success(false)
                        else {
                            pending = result
                            requestPermission()
                        }
                        return@setMethodCallHandler
                    }
                    "start" -> start()
                    "chime" -> chime()
                    "stop" -> stop()
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(null)
            } catch (_: Exception) {
                if (pending === result) pending = null
                // Without the sound, the item on screen is enough.
                if (call.method != "chime") stop()
                result.error("audio_unavailable", "Audio unavailable", null)
            }
        }
    }

    fun permissionResult(granted: Boolean) {
        pending?.success(granted)
        pending = null
    }

    private fun granted() =
        activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    /** A short, quiet sound when an item goes on the bill. The mic stays open. */
    private var tone: ToneGenerator? = null

    private fun chime() {
        val player = tone ?: ToneGenerator(AudioManager.STREAM_MUSIC, 55).also { tone = it }
        player.startTone(ToneGenerator.TONE_PROP_ACK, 120)
    }

    private fun start() {
        check(active == null && activity.hasWindowFocus() && granted())
        check(manager.requestAudioFocus(focus, AudioManager.STREAM_MUSIC,
            AudioManager.AUDIOFOCUS_GAIN_TRANSIENT) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
        val stream = Stream()
        active = stream
        stream.begin()
    }

    fun interrupt() {
        if (active == null) return
        stop()
        channel.invokeMethod("stopped", null)
    }

    private fun stop() {
        val stream = active ?: return
        active = null
        stream.end()
        manager.abandonAudioFocus(focus)
    }

    fun dispose() {
        stop()
        tone?.release()
        tone = null
        permissionResult(false)
        channel.setMethodCallHandler(null)
    }

    private inner class Stream {
        private var mic: AudioRecord? = null
        @Volatile private var listening = false

        // Frames wait here while the screen is busy, so no words are lost.
        private val waiting = ArrayDeque<ByteArray>()
        private var delivering = false

        private val devices = object: AudioDeviceCallback() {
            // Android moves the recording to a connected headset by itself. Only
            // losing the microphone in use ends listening.
            override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) {
                val used = route ?: return
                if (active === this@Stream && removed.any { it.id == used }) interrupt()
            }
        }
        private var route: Int? = null

        @android.annotation.SuppressLint("MissingPermission")
        fun begin() {
            val pcm = AudioFormat.ENCODING_PCM_16BIT
            val input = AudioFormat.CHANNEL_IN_MONO
            val recorder = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,
                16000, input, pcm, maxOf(32000, AudioRecord.getMinBufferSize(16000, input, pcm)))
            mic = recorder
            check(recorder.state == AudioRecord.STATE_INITIALIZED)
            manager.registerAudioDeviceCallback(devices, main)
            recorder.startRecording()
            check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING)
            listening = true
            thread(name = "assist-input") {
                try {
                    val buffer = ByteArray(1280) // 40 ms
                    while (active === this && listening) {
                        val size = recorder.read(buffer, 0, buffer.size)
                        if (!listening) break
                        check(size > 0 && size % 2 == 0)
                        val frame = buffer.copyOf(size)
                        main.post {
                            if (active === this) {
                                route = recorder.routedDevice?.id ?: route
                                waiting.addLast(frame)
                                // Ten seconds behind means the app is stuck.
                                if (waiting.size > 250) fail() else deliver()
                            }
                        }
                    }
                } catch (_: Exception) {
                    fail()
                }
            }
        }

        /** Main thread only: one frame at a time, in order. */
        private fun deliver() {
            if (delivering || active !== this) return
            val frame = waiting.removeFirstOrNull() ?: return
            delivering = true
            channel.invokeMethod("pcm", frame, object : MethodChannel.Result {
                override fun success(value: Any?) {
                    delivering = false
                    deliver()
                }
                override fun error(code: String, message: String?, details: Any?) = fail()
                override fun notImplemented() = fail()
            })
        }

        private fun fail() {
            main.post { if (active === this) interrupt() }
        }

        fun pauseMic() {
            if (!listening) return
            listening = false
            mic?.stop()
        }

        fun end() {
            manager.unregisterAudioDeviceCallback(devices)
            waiting.clear()
            runCatching { pauseMic() }
            mic?.release()
        }
    }
}
