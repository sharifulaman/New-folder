package com.shabbirashab.takzo

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/** Notifications: the nightly summary and update notices. Text is made on the phone; nothing is sent anywhere. */
object Notifier {
    const val SUMMARY = "summary"
    const val UPDATES = "updates"
    const val EXTRA_ROUTE = "takzo_route"

    fun channels(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(SUMMARY, "Nightly summary", NotificationManager.IMPORTANCE_DEFAULT))
        nm.createNotificationChannel(NotificationChannel(UPDATES, "App updates", NotificationManager.IMPORTANCE_HIGH))
    }

    fun allowed(c: Context): Boolean =
        Build.VERSION.SDK_INT < 33 || c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    /** Opens the app at [route] (for example "/settings/update") when tapped. */
    fun open(c: Context, route: String?, requestCode: Int): PendingIntent {
        val i = Intent(c, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (route != null) putExtra(EXTRA_ROUTE, route)
        }
        return PendingIntent.getActivity(c, requestCode, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    fun show(c: Context, id: Int, channel: String, title: String, body: String, route: String? = null,
              actions: List<Pair<String, PendingIntent>> = emptyList()) {
        if (!allowed(c)) return
        channels(c)
        val b = NotificationCompat.Builder(c, channel)
            .setSmallIcon(android.R.drawable.stat_notify_more)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(open(c, route, id))
            .setAutoCancel(true)
        for ((label, intent) in actions) b.addAction(0, label, intent)
        try {
            NotificationManagerCompat.from(c).notify(id, b.build())
        } catch (_: SecurityException) {
            // Permission was taken away.
        }
    }
}
