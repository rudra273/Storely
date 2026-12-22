package com.storely

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Lends the PDFs in cache/bills to the app the person shares them with. */
class BillFileProvider : FileProvider()

/**
 * Opens WhatsApp with a bill's PDF attached; the person picks the chat there.
 * Answers false when neither WhatsApp nor WhatsApp Business is installed.
 */
class WhatsAppShareChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "storely/whatsapp")

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "sharePdf") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                result.success(
                    sharePdf(
                        call.argument<ByteArray>("bytes")!!,
                        // A plain file name: never a path out of the folder.
                        File(call.argument<String>("filename")!!).name,
                    ),
                )
            } catch (error: Exception) {
                result.error("share_failed", "Could not open WhatsApp", null)
            }
        }
    }

    fun dispose() = channel.setMethodCallHandler(null)

    private fun sharePdf(bytes: ByteArray, filename: String): Boolean {
        val installed = PACKAGES.filter {
            activity.packageManager.getLaunchIntentForPackage(it) != null
        }
        if (installed.isEmpty()) return false

        val folder = File(activity.cacheDir, "bills")
        // Keep no copies of earlier customers' bills.
        folder.deleteRecursively()
        folder.mkdirs()
        val file = File(folder, filename).apply { writeBytes(bytes) }
        val uri = FileProvider.getUriForFile(
            activity,
            "${activity.packageName}.bills",
            file,
        )
        val intents = installed.map {
            Intent(Intent.ACTION_SEND)
                .setType("application/pdf")
                .setPackage(it)
                .putExtra(Intent.EXTRA_STREAM, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                .apply { clipData = ClipData.newRawUri(filename, uri) }
        }
        activity.startActivity(
            if (intents.size == 1) {
                intents.single()
            } else {
                Intent.createChooser(intents.first(), null).putExtra(
                    Intent.EXTRA_INITIAL_INTENTS,
                    intents.drop(1).toTypedArray(),
                )
            },
        )
        return true
    }

    private companion object {
        val PACKAGES = listOf("com.whatsapp", "com.whatsapp.w4b")
    }
}
