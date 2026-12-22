package com.shabbirashab.takzo

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager

/**
 * Keep it short: drop non-bank SMS, put bank SMS in the queue, then let a worker read it.
 * OTP messages are dropped here too, so a code is never even written to the queue.
 */
class SmsReceiver : BroadcastReceiver() {
    private val otp = Regex("\\bOTP\\b|one.?time (?:pass|pin)|verification code|security code", RegexOption.IGNORE_CASE)

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        if (parts.isEmpty()) return
        // A long SMS arrives in parts. Join them.
        val sender = parts[0].originatingAddress ?: return
        val body = parts.joinToString("") { it.messageBody ?: "" }
        val at = parts[0].timestampMillis.takeIf { it > 0 } ?: System.currentTimeMillis()

        if (otp.containsMatchIn(body)) return
        if (!SmsGate.isBank(context, sender, body)) return

        SmsQueue.add(context, sender, body, at)

        val listener = SmsBridge.foregroundListener
        if (listener != null) {
            Handler(Looper.getMainLooper()).post { listener() }
        } else {
            WorkManager.getInstance(context).enqueueUniqueWork(
                "sms-drain", ExistingWorkPolicy.APPEND_OR_REPLACE,
                OneTimeWorkRequestBuilder<SmsWorker>().build()
            )
        }
    }
}
