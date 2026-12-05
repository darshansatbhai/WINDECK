package com.example.windeck

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "windeck/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName") ?: "windeck_file"
                        if (sourcePath == null) {
                            result.error("bad_args", "sourcePath is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(saveToDownloads(File(sourcePath), fileName))
                        } catch (e: Exception) {
                            result.error("save_failed", e.message ?: "Could not save file", null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "windeck/island")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supported" -> result.success(
                        DynamicIslandService.canDraw(applicationContext)
                    )

                    "prepare" -> {
                        DynamicIslandService.prepare(applicationContext)
                        result.success(true)
                    }

                    "show" -> {
                        DynamicIslandService.show(
                            applicationContext,
                            call.argument<String>("title") ?: "WinDeck",
                            call.argument<String>("subtitle") ?: "Connected",
                            call.argument<Boolean>("connected") ?: true,
                        )
                        result.success(true)
                    }

                    "hide" -> {
                        DynamicIslandService.hide(applicationContext)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Copies [source] into the shared Downloads/WinDeck folder so it shows up in
     * the Files app and any file manager, and returns that public path.
     */
    private fun saveToDownloads(source: File, fileName: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, guessMimeType(fileName))
                put(
                    MediaStore.Downloads.RELATIVE_PATH,
                    Environment.DIRECTORY_DOWNLOADS + "/WinDeck"
                )
                put(MediaStore.Downloads.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create the download entry")

            resolver.openOutputStream(uri).use { output ->
                if (output == null) throw IllegalStateException("Could not open output stream")
                source.inputStream().use { input -> input.copyTo(output) }
            }

            val done = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
            resolver.update(uri, done, null, null)

            return File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                "WinDeck/$fileName"
            ).absolutePath
        }

        @Suppress("DEPRECATION")
        val dir = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            "WinDeck"
        )
        if (!dir.exists() && !dir.mkdirs()) {
            throw IllegalStateException("Could not create Downloads/WinDeck")
        }
        val target = File(dir, fileName)
        source.copyTo(target, overwrite = true)
        return target.absolutePath
    }

    private fun guessMimeType(fileName: String): String {
        return when (fileName.substringAfterLast('.', "").lowercase()) {
            "jpg", "jpeg" -> "image/jpeg"
            "png" -> "image/png"
            "gif" -> "image/gif"
            "webp" -> "image/webp"
            "pdf" -> "application/pdf"
            "apk" -> "application/vnd.android.package-archive"
            "mp4" -> "video/mp4"
            "mp3" -> "audio/mpeg"
            "txt" -> "text/plain"
            "zip" -> "application/zip"
            else -> "application/octet-stream"
        }
    }
}
