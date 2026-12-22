package com.shabbirashab.takzo

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Card vault protection that only Android can do:
 * - setSecure: no screenshots and no preview in the recent-apps list (FLAG_SECURE).
 * - copySensitive: puts text on the clipboard marked "sensitive" (hidden from the clipboard preview),
 *   and clears it after [clearAfterMs] unless the user has copied something else since.
 */
object ScreenGuard {
    const val CHANNEL = "takzo/screen"
    private val handler = Handler(Looper.getMainLooper())
    private var clearTask: Runnable? = null

    fun attach(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecure" -> {
                    val on = call.argument<Boolean>("on") == true
                    activity.runOnUiThread {
                        if (on) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                }
                "copySensitive" -> {
                    val text = call.argument<String>("text") ?: ""
                    val ms = (call.argument<Number>("clearAfterMs") ?: 30000).toLong()
                    copySensitive(activity.applicationContext, text, ms)
                    result.success(null)
                }
                "clearClipboard" -> {
                    clear(activity.applicationContext, null)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun copySensitive(context: Context, text: String, clearAfterMs: Long) {
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val clip = ClipData.newPlainText("", text)
        clip.description.extras = PersistableBundle().apply {
            putBoolean("android.content.extra.IS_SENSITIVE", true)
        }
        cm.setPrimaryClip(clip)
        clearTask?.let { handler.removeCallbacks(it) }
        val task = Runnable { clear(context, text) }
        clearTask = task
        handler.postDelayed(task, clearAfterMs)
    }

    /** [onlyIfText]: clear only when the clipboard still holds it (when Android lets us look). */
    private fun clear(context: Context, onlyIfText: String?) {
        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        if (onlyIfText != null) {
            val now = try { cm.primaryClip?.getItemAt(0)?.text?.toString() } catch (e: Exception) { null }
            if (now != null && now != onlyIfText) return // the user copied something else
        }
        if (Build.VERSION.SDK_INT >= 28) cm.clearPrimaryClip() else cm.setPrimaryClip(ClipData.newPlainText("", ""))
    }
}
