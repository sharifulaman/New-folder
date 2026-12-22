package com.shabbirashab.takzo

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Saves a finished PDF or a locked backup into Downloads/Takzo. No storage permission needed on Android 10 and newer. */
object FileSaver {
    const val CHANNEL = "takzo/files"

    fun attach(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "saveToDownloads") return@setMethodCallHandler result.notImplemented()
            val name = call.argument<String>("name") ?: "takzo-report.pdf"
            val mime = call.argument<String>("mime") ?: "application/pdf"
            val bytes = call.argument<ByteArray>("bytes")
            if (bytes == null) return@setMethodCallHandler result.error("no_bytes", "Nothing to save", null)
            try {
                result.success(save(context, name, bytes, mime))
            } catch (e: Exception) {
                result.error("save_failed", e.message, null)
            }
        }
    }

    private fun save(context: Context, name: String, bytes: ByteArray, mime: String): String {
        if (Build.VERSION.SDK_INT >= 29) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, mime)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Takzo")
            }
            val uri = context.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create the file")
            context.contentResolver.openOutputStream(uri)!!.use { it.write(bytes) }
        } else {
            // Android 9 and older: app-specific folder, no permission needed.
            val dir = File(context.getExternalFilesDir(null), "reports").apply { mkdirs() }
            File(dir, name).writeBytes(bytes)
            return "Takzo/reports/$name"
        }
        return "Downloads/Takzo/$name"
    }
}
