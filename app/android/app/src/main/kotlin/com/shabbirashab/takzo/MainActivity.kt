package com.shabbirashab.takzo

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private lateinit var channel: MethodChannel
    private lateinit var schedule: MethodChannel
    private var pendingPermission: MethodChannel.Result? = null
    private var pendingNotify: MethodChannel.Result? = null
    private var pendingRoute: String? = null
    private val smsPermissions = arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        pendingRoute = intent?.getStringExtra(Notifier.EXTRA_ROUTE)
        ScreenGuard.attach(this, messenger)
        FileSaver.attach(applicationContext, messenger)
        AppIcon.attach(applicationContext, messenger)

        channel = MethodChannel(messenger, SmsBridge.CHANNEL)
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

        // Background jobs, notifications, updates.
        schedule = MethodChannel(messenger, "takzo/schedule")
        schedule.setMethodCallHandler { call, result ->
            when (call.method) {
                "askNotifications" -> {
                    if (Notifier.allowed(this)) result.success(true)
                    else {
                        pendingNotify = result
                        if (Build.VERSION.SDK_INT >= 33) requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4202)
                    }
                }
                "setNightlySummary" -> {
                    if (call.arguments == true) SummaryWorker.schedule(applicationContext) else SummaryWorker.cancel(applicationContext)
                    result.success(null)
                }
                "setUpdateCheck" -> {
                    UpdateWorker.configure(applicationContext, call.argument<Boolean>("on") == true)
                    result.success(null)
                }
                "setDriveBackup" -> {
                    DriveBackupWorker.configure(applicationContext, call.arguments == true)
                    result.success(null)
                }
                "takeRoute" -> {
                    result.success(pendingRoute)
                    pendingRoute = null
                }
                "versionCode" -> result.success(Installer.versionCode(this))
                "versionName" -> result.success(Installer.versionName(this))
                "isWifi" -> result.success(UpdateWorker.isUnmetered(this))
                "canInstall" -> result.success(Build.VERSION.SDK_INT < 26 || packageManager.canRequestPackageInstalls())
                "openInstallSettings" -> {
                    if (Build.VERSION.SDK_INT >= 26) {
                        startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                    }
                    result.success(null)
                }
                "install" -> {
                    val file = File(call.argument<String>("path")!!)
                    val problem = Installer.check(this, file)
                    if (problem != null) result.success(problem)
                    else {
                        Installer.install(this, file)
                        result.success(null)
                    }
                }
                "notify" -> {
                    Notifier.show(this, 2303, Notifier.UPDATES, call.argument<String>("title") ?: "Takzo", call.argument<String>("body") ?: "")
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    // A notification was tapped while the app was open.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(Notifier.EXTRA_ROUTE)?.let { schedule.invokeMethod("openRoute", it) }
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
        if (code == 4202) {
            pendingNotify?.success(results.isNotEmpty() && results[0] == PackageManager.PERMISSION_GRANTED)
            pendingNotify = null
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
