package br.app.dispensalivre.dispensa_livre

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private val channelName = "br.app.dispensalivre/image_compressor"
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "compressToJpeg") {
                    val path = call.argument<String>("path")
                    val maxDim = call.argument<Int>("maxDim") ?: 720
                    val quality = call.argument<Int>("quality") ?: 75
                    val maxBytes = call.argument<Int>("maxBytes") ?: (280 * 1024)

                    if (path.isNullOrEmpty()) {
                        result.error("invalid_args", "path is required", null)
                        return@setMethodCallHandler
                    }

                    executor.execute {
                        try {
                            val bytes = compressImage(path, maxDim, quality, maxBytes)
                            runOnUiThread { result.success(bytes) }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("compress_failed", e.message, null)
                            }
                        }
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun compressImage(
        path: String,
        maxDim: Int,
        quality: Int,
        maxBytes: Int,
    ): ByteArray {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)

        var inSampleSize = 1
        val largest = max(bounds.outWidth, bounds.outHeight)
        if (largest > maxDim) {
            while (largest / (inSampleSize * 2) >= maxDim) {
                inSampleSize *= 2
            }
        }

        val decodeOpts = BitmapFactory.Options().apply { this.inSampleSize = inSampleSize }
        var bitmap = BitmapFactory.decodeFile(path, decodeOpts)
            ?: throw IllegalArgumentException("Could not decode image at $path")

        val rotation = readExifRotation(path)
        if (rotation != 0f) {
            val matrix = Matrix().apply { postRotate(rotation) }
            val rotated = Bitmap.createBitmap(
                bitmap,
                0,
                0,
                bitmap.width,
                bitmap.height,
                matrix,
                true,
            )
            if (rotated != bitmap) {
                bitmap.recycle()
                bitmap = rotated
            }
        }

        val currentMax = max(bitmap.width, bitmap.height)
        if (currentMax > maxDim) {
            val scale = maxDim.toFloat() / currentMax.toFloat()
            val targetW = max(1, (bitmap.width * scale).roundToInt())
            val targetH = max(1, (bitmap.height * scale).roundToInt())
            val scaled = Bitmap.createScaledBitmap(bitmap, targetW, targetH, true)
            if (scaled != bitmap) {
                bitmap.recycle()
                bitmap = scaled
            }
        }

        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)
        if (out.size() > maxBytes && quality > 60) {
            out.reset()
            bitmap.compress(Bitmap.CompressFormat.JPEG, 60, out)
        }
        bitmap.recycle()
        return out.toByteArray()
    }

    private fun readExifRotation(path: String): Float {
        return try {
            val exif = ExifInterface(path)
            when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
        } catch (_: Exception) {
            0f
        }
    }
}
