package com.shabbirashab.takzo

import android.content.Context
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.Calendar
import java.util.concurrent.TimeUnit

/** Nightly summary at 10:00 PM: Dart adds up today (summaryWorkerMain), Kotlin shows it. Then the next night is planned. */
class SummaryWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        BackgroundDart.run(applicationContext, "package:takzo/platform/summary_worker.dart", "summaryWorkerMain", 60) { call, result ->
            if (call.method == "notify") {
                Notifier.show(applicationContext, 2201, Notifier.SUMMARY,
                    call.argument<String>("title") ?: "Takzo", call.argument<String>("body") ?: "", "/today")
                result.success(null)
            } else result.notImplemented()
        }
        schedule(applicationContext)
        return Result.success()
    }

    companion object {
        private const val NAME = "nightly_summary"

        /** Plans the next 10:00 PM (phone time). */
        fun schedule(c: Context) {
            val now = Calendar.getInstance()
            val next = (now.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 22); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                if (!after(now)) add(Calendar.DAY_OF_MONTH, 1)
            }
            val req = OneTimeWorkRequestBuilder<SummaryWorker>()
                .setInitialDelay(next.timeInMillis - now.timeInMillis, TimeUnit.MILLISECONDS)
                .build()
            WorkManager.getInstance(c).enqueueUniqueWork(NAME, ExistingWorkPolicy.REPLACE, req)
        }

        fun cancel(c: Context) = WorkManager.getInstance(c).cancelUniqueWork(NAME)
    }
}
