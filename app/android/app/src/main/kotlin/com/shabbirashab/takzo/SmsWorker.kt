package com.shabbirashab.takzo

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Starts a background Flutter engine, runs smsWorkerMain (Dart), waits until it says done. */
class SmsWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val latch = CountDownLatch(1)
        val main = Handler(Looper.getMainLooper())
        var engine: FlutterEngine? = null
        main.post {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(applicationContext)
            loader.ensureInitializationCompleteAsync(applicationContext, null, main) {
                val e = FlutterEngine(applicationContext)
                engine = e
                val messenger = e.dartExecutor.binaryMessenger
                MethodChannel(messenger, SmsBridge.CHANNEL).setMethodCallHandler { call, result ->
                    if (!SmsBridge.handle(applicationContext, call, result)) result.notImplemented()
                }
                MethodChannel(messenger, "takzo/sms_worker").setMethodCallHandler { call, result ->
                    if (call.method == "done") { result.success(null); latch.countDown() } else result.notImplemented()
                }
                e.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "package:takzo/sms/sms_worker.dart", "smsWorkerMain")
                )
            }
        }
        val finished = latch.await(90, TimeUnit.SECONDS)
        main.post { engine?.destroy() }
        return if (finished) Result.success() else Result.retry()
    }
}
