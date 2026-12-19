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
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.atomic.AtomicBoolean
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
        if (it != AudioManager.AUDIOFOCUS_GAIN) main.post { interrupt() }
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
                    "pauseMic" -> active?.pauseMic()
                    "drained" -> {
                        result.success(active?.drained() ?: true)
                        return@setMethodCallHandler
                    }
                    "stop" -> stop()
                    "flush" -> active?.flush()
                    "play" -> active?.enqueue(call.arguments as ByteArray)
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(null)
            } catch (_: Exception) {
                if (pending === result) pending = null
                stop()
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
        permissionResult(false)
        channel.setMethodCallHandler(null)
    }

    private inner class Stream {
        private val queue = ArrayBlockingQueue<Pair<Int, ByteArray>>(64)
        private val outstanding = AtomicBoolean()
        @Volatile private var generation = 0
        private var mic: AudioRecord? = null
        private var track: AudioTrack? = null
        private var echo: AcousticEchoCanceler? = null
        private var writer: Thread? = null
        @Volatile private var listening = false
        private var frames = 0

        private val devices = object: AudioDeviceCallback() {
            // The first added callback enumerates the current routes.
            private var initial = true
            override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) {
                if (!initial && active === this@Stream) interrupt()
                initial = false
            }
            override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) {
                if (active === this@Stream) interrupt()
            }
        }

        @android.annotation.SuppressLint("MissingPermission")
        fun begin() {
            val pcm = AudioFormat.ENCODING_PCM_16BIT
            val input = AudioFormat.CHANNEL_IN_MONO
            val output = AudioFormat.CHANNEL_OUT_MONO
            val recorder = AudioRecord(MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                16000, input, pcm, maxOf(6400, AudioRecord.getMinBufferSize(16000, input, pcm)))
            mic = recorder
            check(recorder.state == AudioRecord.STATE_INITIALIZED)
            if (AcousticEchoCanceler.isAvailable()) {
                echo = AcousticEchoCanceler.create(recorder.audioSessionId)
                echo?.enabled = true
            }
            val player = AudioTrack(AudioManager.STREAM_MUSIC, 24000, output, pcm,
                maxOf(9600, AudioTrack.getMinBufferSize(24000, output, pcm)), AudioTrack.MODE_STREAM)
            track = player
            check(player.state == AudioTrack.STATE_INITIALIZED)
            manager.registerAudioDeviceCallback(devices, main)
            player.play()
            recorder.startRecording()
            check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING)
            listening = true
            thread(name = "assist-input") {
                runStream {
                    val buffer = ByteArray(1280) // 40 ms
                    while (active === this && listening) {
                        val size = recorder.read(buffer, 0, buffer.size)
                        if (!listening) break
                        check(size > 0 && size % 2 == 0)
                        if (!outstanding.compareAndSet(false, true)) continue
                        val frame = buffer.copyOf(size)
                        main.post {
                            if (active === this) {
                                channel.invokeMethod("pcm", frame, object : MethodChannel.Result {
                                    override fun success(value: Any?) = outstanding.set(false)
                                    override fun error(code: String, message: String?, details: Any?) = fail()
                                    override fun notImplemented() = fail()
                                })
                            }
                        }
                    }
                }
            }
            writer = thread(name = "assist-output") {
                runStream {
                    while (active === this) {
                        val (epoch, frame) = queue.take()
                        var offset = 0
                        while (active === this && epoch == generation && offset < frame.size) {
                            val sent = synchronized(queue) {
                                if (epoch != generation || active !== this) 0
                                else player.write(frame, offset, frame.size - offset, AudioTrack.WRITE_NON_BLOCKING)
                            }
                            check(sent >= 0)
                            if (sent == 0) Thread.sleep(8) else offset += sent
                        }
                    }
                }
            }
        }

        private fun runStream(block: () -> Unit) {
            try { block() } catch (_: Exception) { fail() }
        }

        private fun fail() {
            main.post { if (active === this) interrupt() }
        }

        fun enqueue(bytes: ByteArray) {
            require(bytes.isNotEmpty() && bytes.size <= 48000 && bytes.size % 2 == 0)
            check(queue.offer(generation to bytes))
            frames += bytes.size / 2
        }

        fun pauseMic() {
            if (!listening) return
            listening = false
            mic?.stop()
        }

        fun drained() = (track?.playbackHeadPosition ?: 0) >= frames

        fun flush() = synchronized(queue) {
            frames = 0
            generation++
            queue.clear()
            track?.pause()
            track?.flush()
            track?.play()
        }

        fun end() {
            manager.unregisterAudioDeviceCallback(devices)
            writer?.interrupt()
            runCatching { pauseMic() }
            echo?.release()
            mic?.release()
            synchronized(queue) {
                queue.clear()
                track?.release()
            }
        }
    }
}
