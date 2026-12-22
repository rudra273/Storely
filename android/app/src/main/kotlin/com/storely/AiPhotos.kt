package com.storely

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class AiPhotoProvider : FileProvider()

/** Private, temporary camera output. Only recognised text and a thumbnail go to Dart. */
class AiPhotos(private val activity: MainActivity) {
    private var pending: MethodChannel.Result? = null
    private var photo: File? = null
    private val camera = activity.registerForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        read(if (ok) photo?.let { Uri.fromFile(it) } else null)
    }
    private val gallery = activity.registerForActivityResult(ActivityResultContracts.GetContent()) { read(it) }
    private val permission = activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) {
        if (it) capture() else finish(null)
    }

    fun bind(messenger: BinaryMessenger) {
        MethodChannel(messenger, "storely/ai/photo").setMethodCallHandler { call, result ->
            if (pending != null) {
                result.error("busy", "Already reading", null)
            } else {
                pending = result
                try {
                    when (call.method) {
                        "gallery" -> gallery.launch("image/*")
                        "camera" -> if (activity.checkSelfPermission(Manifest.permission.CAMERA) ==
                            PackageManager.PERMISSION_GRANTED) capture() else permission.launch(Manifest.permission.CAMERA)
                        else -> finish(null)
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

    private fun read(uri: Uri?) {
        if (uri == null || pending == null) return finish(null)
        try {
            val image = InputImage.fromFilePath(activity, uri)
            val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            reader.process(image).addOnSuccessListener { result ->
                val preview = image.bitmapInternal?.let {
                    val scale = 352.0 / maxOf(it.width, it.height)
                    val bmp = Bitmap.createScaledBitmap(it, maxOf(1,(it.width*scale).toInt()), maxOf(1,(it.height*scale).toInt()), true)
                    ByteArrayOutputStream().apply { bmp.compress(Bitmap.CompressFormat.JPEG, 75, this) }.toByteArray()
                }
                finish(mapOf("text" to result.text.take(6000), "preview" to preview))
            }.addOnFailureListener { fail() }.addOnCompleteListener { reader.close() }
        } catch (_: Exception) { fail() }
    }

    private fun fail() {
        pending?.error("photo", "Could not read the photo", null)
        dispose()
    }
    private fun finish(value: Any?) {
        pending?.success(value)
        dispose()
    }
    fun dispose() {
        pending = null
        photo?.delete()
        photo = null
    }
}
