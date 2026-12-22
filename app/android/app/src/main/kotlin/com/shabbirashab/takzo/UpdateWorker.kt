package com.shabbirashab.takzo

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/** Once a day: Dart (updateWorkerMain) checks version.json, downloads on Wi-Fi if allowed, and asks to notify. */
class UpdateWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        BackgroundDart.run(applicationContext, "package:takzo/update/update_worker.dart", "updateWorkerMain", 9 * 60) { call, result ->
            when (call.method) {
                "isWifi" -> result.success(isUnmetered(applicationContext))
                "versionCode" -> result.success(Installer.versionCode(applicationContext))
                "notify" -> {
                    Notifier.show(applicationContext, 2301, Notifier.UPDATES,
                        call.argument<String>("title") ?: "Takzo", call.argument<String>("body") ?: "", "/settings/update",
                        listOf(
                            call.argument<String>("update").orEmpty() to Notifier.open(applicationContext, "/settings/update?install=1", 2311),
                            call.argument<String>("later").orEmpty() to Notifier.open(applicationContext, null, 2312),
                        ).filter { it.first.isNotEmpty() })
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        return Result.success()
    }

    companion object {
        private const val NAME = "update_check"

        fun isUnmetered(c: Context): Boolean {
            val cm = c.getSystemService(ConnectivityManager::class.java)
            val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return false
            return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
        }

        fun configure(c: Context, on: Boolean) {
            val wm = WorkManager.getInstance(c)
            if (!on) {
                wm.cancelUniqueWork(NAME)
                return
            }
            val req = PeriodicWorkRequestBuilder<UpdateWorker>(1, TimeUnit.DAYS)
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                .build()
            wm.enqueueUniquePeriodicWork(NAME, ExistingPeriodicWorkPolicy.KEEP, req)
        }
    }
}
