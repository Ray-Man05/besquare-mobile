package com.fstmarrakech.smart_absence

import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.fstmarrakech.smart_absence/frames"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "extractFrames") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                val maxFrames = (call.argument<Int>("maxFrames") ?: 8).coerceIn(1, 8)
                if (path.isNullOrEmpty()) {
                    result.error("ARGS", "path is required", null)
                    return@setMethodCallHandler
                }
                try {
                    result.success(extractFrames(path, maxFrames))
                } catch (e: Exception) {
                    result.error("FRAMES_ERROR", e.message ?: "Could not extract frames", null)
                }
            }
    }

    private fun extractFrames(path: String, maxFrames: Int): List<ByteArray> {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val durationMs = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 0L
            val frames = mutableListOf<ByteArray>()
            if (durationMs <= 0L) {
                retriever.getFrameAtTime(-1, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                    ?.let { frames.add(compressFrame(it)) }
            } else {
                for (i in 0 until maxFrames) {
                    val timeUs = ((i + 0.5) * durationMs * 1000.0 / maxFrames).toLong()
                    val bitmap = retriever.getFrameAtTime(
                        timeUs,
                        MediaMetadataRetriever.OPTION_CLOSEST
                    ) ?: continue
                    frames.add(compressFrame(bitmap))
                }
            }
            return frames
        } finally {
            retriever.release()
        }
    }

    private fun compressFrame(source: Bitmap): ByteArray {
        val maxSide = 1024
        val longSide = maxOf(source.width, source.height)
        val bitmap: Bitmap
        var created: Bitmap? = null
        if (longSide > maxSide) {
            val scale = maxSide.toFloat() / longSide
            val w = (source.width * scale).toInt().coerceAtLeast(1)
            val h = (source.height * scale).toInt().coerceAtLeast(1)
            created = Bitmap.createScaledBitmap(source, w, h, true)
            bitmap = created
        } else {
            bitmap = source
        }
        val out = ByteArrayOutputStream()
        try {
            bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
            return out.toByteArray()
        } finally {
            if (created != null && created !== source) created.recycle()
            if (source !== bitmap) source.recycle()
        }
    }
}
