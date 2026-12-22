package com.shabbirashab.takzo

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private lateinit var channel: MethodChannel
    private var pendingPermission: MethodChannel.Result? = null
    private val smsPermissions = arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SmsBridge.CHANNEL)
        ScreenGuard.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        FileSaver.attach(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        channel.setMethodCallHandler { call, result ->
            if (SmsBridge.handle(applicationContext, call, result)) return@setMethodCallHandler
            when (call.method) {
                "hasPermission" -> result.success(hasSmsPermission())
                "requestPermission" -> {
                    if (hasSmsPermission()) result.success(true)
                    else {
                        pendingPermission = result
                        requestPermissions(smsPermissions, 4201)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasSmsPermission() = smsPermissions.all {
        checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, perms, results)
        if (code == 4201) {
            pendingPermission?.success(results.isNotEmpty() && results.all { it == PackageManager.PERMISSION_GRANTED })
            pendingPermission = null
        }
    }

    // While the app is on screen the receiver hands new SMS straight to Dart.
    override fun onResume() {
        super.onResume()
        SmsBridge.foregroundListener = { channel.invokeMethod("smsArrived", null) }
    }

    override fun onPause() {
        SmsBridge.foregroundListener = null
        super.onPause()
    }
}
