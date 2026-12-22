package com.shabbirashab.takzo

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Change app icon (screen 22). Each of the 56 icons is an <activity-alias> in the manifest.
 * Turn on the new one first, then turn off the others, so there is always one launcher icon.
 * "My own photo" cannot be a real app icon on Android, so it is a home screen shortcut.
 */
object AppIcon {
    const val CHANNEL = "takzo/icon"

    fun attach(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "setIcon" -> {
                        val id = call.argument<String>("id")!!
                        val all = call.argument<List<String>>("all")!!
                        setIcon(context, id, all)
                        result.success(true)
                    }
                    "pinPhoto" -> {
                        val bytes = call.argument<ByteArray>("bytes")!!
                        result.success(pinPhoto(context, bytes))
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("icon_failed", e.message, null)
            }
        }
    }

    private fun alias(context: Context, id: String) = ComponentName(context, "${context.packageName}.Icon_$id")

    private fun setIcon(context: Context, id: String, all: List<String>) {
        val pm = context.packageManager
        pm.setComponentEnabledSetting(alias(context, id), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
        for (other in all) {
            if (other == id) continue
            pm.setComponentEnabledSetting(alias(context, other), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
        }
    }

    /** Returns false when the launcher does not allow pinned shortcuts. */
    private fun pinPhoto(context: Context, bytes: ByteArray): Boolean {
        if (!ShortcutManagerCompat.isRequestPinShortcutSupported(context)) return false
        val src = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return false
        val side = minOf(src.width, src.height)
        val square = Bitmap.createBitmap(src, (src.width - side) / 2, (src.height - side) / 2, side, side)
        val icon = Bitmap.createScaledBitmap(square, 432, 432, true)
        val intent = Intent(context, MainActivity::class.java).apply { action = Intent.ACTION_MAIN }
        val info = ShortcutInfoCompat.Builder(context, "takzo_photo")
            .setShortLabel("Takzo")
            .setIcon(IconCompat.createWithAdaptiveBitmap(icon))
            .setIntent(intent)
            .build()
        return ShortcutManagerCompat.requestPinShortcut(context, info, null)
    }
}
