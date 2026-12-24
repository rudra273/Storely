package com.storely

import android.os.Build
import java.io.File
import java.util.UUID
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val photos = AiPhotos(this)
    private var voice: AssistAudioChannel? = null
    private var speech: AssistSpeechChannel? = null
    private var dictation: AiDictationChannel? = null
    private val micPermission = registerForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.RequestPermission()
    ) { granted -> voice?.permissionResult(granted) }

    private var usbPrinter: UsbPrinterChannel? = null
    private var whatsAppShare: WhatsAppShareChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        photos.bind(flutterEngine.dartExecutor.binaryMessenger)
        voice = AssistAudioChannel(this, flutterEngine.dartExecutor.binaryMessenger) {
            micPermission.launch(android.Manifest.permission.RECORD_AUDIO)
        }
        speech = AssistSpeechChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        dictation = AiDictationChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        usbPrinter = UsbPrinterChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        whatsAppShare = WhatsAppShareChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "storely/window")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installationId" -> try {
                        val file = File(noBackupFilesDir, "storely-installation")
                        val id = if (file.exists()) {
                            UUID.fromString(file.readText())
                        } else {
                            UUID.randomUUID().also { file.writeText(it.toString()) }
                        }
                        result.success(id.toString())
                    } catch (error: Exception) {
                        result.error("unavailable", "Installation storage unavailable", null)
                    }
                    "setSecure" -> {
                        setSecure(call.argument<Boolean>("secure") == true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onPause() {
        voice?.interrupt()
        speech?.stop()
        dictation?.cancel()
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        photos.dispose()
        voice?.dispose()
        voice = null
        speech?.dispose()
        speech = null
        dictation?.dispose()
        dictation = null
        usbPrinter?.dispose()
        usbPrinter = null
        whatsAppShare?.dispose()
        whatsAppShare = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /**
     * Hides app content from the recent-apps preview while App Lock is on.
     * Android 13+ can hide just the preview (screenshots keep working);
     * older versions need FLAG_SECURE.
     */
    private fun setSecure(secure: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(!secure)
        } else if (secure) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
