package com.shabbirashab.takzo

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Runs one Dart function in a background Flutter engine (no screen), for workers.
 * Dart talks back on the "takzo/background" channel and calls "done" when it has finished.
 * [onCall] gets every other call (for example "notify").
 */
object BackgroundDart {
    const val CHANNEL = "takzo/background"

    fun run(context: Context, library: String, function: String, timeoutSec: Long, onCall: (MethodCall, MethodChannel.Result) -> Unit): Boolean {
        val latch = CountDownLatch(1)
        val main = Handler(Looper.getMainLooper())
        var engine: FlutterEngine? = null
        main.post {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationCompleteAsync(context, null, main) {
                val e = FlutterEngine(context)
                engine = e
                MethodChannel(e.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
                    if (call.method == "done") {
                        result.success(null)
                        latch.countDown()
                    } else onCall(call, result)
                }
                e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint(loader.findAppBundlePath(), library, function))
            }
        }
        val finished = latch.await(timeoutSec, TimeUnit.SECONDS)
        main.post { engine?.destroy() }
        return finished
    }
}
