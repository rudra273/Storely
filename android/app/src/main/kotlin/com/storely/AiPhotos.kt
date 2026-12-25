package com.storely

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.concurrent.thread

class AiPhotoProvider : FileProvider()

/**
 * Photos of a supplier bill or an item list, shrunk and turned upright. They are written again as
 * new JPEGs, so the place and time stored inside a photo never leave the phone.
 */
class AiPhotos(private val activity: MainActivity) {
    private var pending: MethodChannel.Result? = null
    private var photo: File? = null
    private val camera = activity.registerForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        read(if (ok) listOfNotNull(photo?.let { Uri.fromFile(it) }) else emptyList())
    }
    private val gallery =
        activity.registerForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(MAX)) { read(it) }
    private val permission = activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) {
        if (it) capture() else fail("camera")
    }

    fun bind(messenger: BinaryMessenger) {
        MethodChannel(messenger, "storely/ai/photo").setMethodCallHandler { call, result ->
            if (pending != null) {
                result.error("busy", "Already choosing photos", null)
            } else {
                pending = result
                try {
                    when (call.method) {
                        "gallery" -> gallery.launch(
                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                        )
                        "camera" -> if (activity.checkSelfPermission(Manifest.permission.CAMERA) ==
                            PackageManager.PERMISSION_GRANTED) capture() else permission.launch(Manifest.permission.CAMERA)
                        else -> finish(emptyList())
                    }
                } catch (_: Exception) { fail() }
            }
        }
    }

    private fun capture() {
        try {
            val dir = File(activity.cacheDir, "ai-camera").apply { mkdirs() }
            val file = File.createTempFile("bill", ".jpg", dir)
            photo = file
            camera.launch(FileProvider.getUriForFile(activity, activity.packageName + ".ai.photos", file))
        } catch (_: Exception) { fail() }
    }

    private fun read(uris: List<Uri>) {
        if (uris.isEmpty() || pending == null) return finish(emptyList())
        thread {
            val pages = try {
                uris.take(MAX).map(::shrink)
            } catch (_: Exception) { null } catch (_: OutOfMemoryError) { null }
            activity.runOnUiThread { if (pages == null) fail() else finish(pages) }
        }
    }

    private fun shrink(uri: Uri): ByteArray {
        val files = activity.contentResolver
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        files.openInputStream(uri)!!.use { BitmapFactory.decodeStream(it, null, size) }
        val long = maxOf(size.outWidth, size.outHeight)
        require(long > 0)
        var sample = 1
        while (long / (sample * 2) >= LONG_SIDE) sample *= 2
        val turn = files.openInputStream(uri)!!.use {
            when (ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, 0)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
        }
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val full = files.openInputStream(uri)!!.use { BitmapFactory.decodeStream(it, null, options)!! }
        val scale = minOf(1f, LONG_SIDE.toFloat() / maxOf(full.width, full.height))
        val change = Matrix().apply { postScale(scale, scale); postRotate(turn) }
        val page = Bitmap.createBitmap(full, 0, 0, full.width, full.height, change, true)
        var bytes = ByteArray(0)
        for (quality in intArrayOf(82, 70, 55, 40)) {
            bytes = ByteArrayOutputStream().apply { page.compress(Bitmap.CompressFormat.JPEG, quality, this) }.toByteArray()
            if (bytes.size <= MAX_BYTES) break
        }
        if (page !== full) full.recycle()
        page.recycle()
        return bytes
    }

    private fun fail(code: String = "photo") {
        pending?.error(code, "Could not use the photo", null)
        dispose()
    }
    private fun finish(pages: List<ByteArray>) {
        pending?.success(pages)
        dispose()
    }
    fun dispose() {
        pending = null
        photo?.delete()
        photo = null
    }

    private companion object {
        const val MAX = 5
        const val LONG_SIDE = 2000
        // Five of these stay under the server's limit.
        const val MAX_BYTES = 1_050_000
    }
}
