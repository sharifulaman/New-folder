package com.shabbirashab.takzo

import android.content.Context
import android.provider.Telephony
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The calls Dart makes to read SMS. Used by the main screen and by the background worker. */
object SmsBridge {
    const val CHANNEL = "takzo/sms"

    /** Set while the app is on screen. The receiver then hands messages to it directly. */
    @Volatile var foregroundListener: (() -> Unit)? = null

    /** Returns true when the call was handled here. */
    fun handle(c: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "setGateTokens" -> {
                @Suppress("UNCHECKED_CAST")
                SmsGate.setTokens(c, (call.arguments as List<String>))
                result.success(null)
            }
            "takeQueue" -> result.success(SmsQueue.claim(c))
            "ack" -> {
                @Suppress("UNCHECKED_CAST")
                SmsQueue.ack(c, (call.arguments as List<String>).toSet())
                result.success(null)
            }
            "readInbox" -> result.success(readInbox(c, (call.arguments as Number).toLong()))
            else -> return false
        }
        return true
    }

    /** Bank messages in the phone inbox since [since], oldest first. Others are never returned. */
    private fun readInbox(c: Context, since: Long): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        try {
            c.contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
                "${Telephony.Sms.DATE} >= ?", arrayOf(since.toString()),
                "${Telephony.Sms.DATE} ASC"
            )?.use { cur ->
                while (cur.moveToNext() && out.size < 3000) {
                    val sender = cur.getString(0) ?: continue
                    val body = cur.getString(1) ?: continue
                    if (SmsGate.isBank(c, sender, body)) {
                        out.add(mapOf("sender" to sender, "body" to body, "at" to cur.getLong(2)))
                    }
                }
            }
        } catch (_: SecurityException) {
            // No permission yet: return nothing.
        }
        return out
    }
}
