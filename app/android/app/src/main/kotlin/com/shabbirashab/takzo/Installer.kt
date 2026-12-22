package com.shabbirashab.takzo

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import java.io.File
import java.security.MessageDigest

/**
 * Big updates (section 13). Before installing, the APK must:
 *  1. be for this app (same package name),
 *  2. be signed with the same key as the app on this phone,
 *  3. be newer.
 * If any check fails, the file is deleted and nothing is installed.
 * Android 12+ may install without asking if the conditions are met; otherwise Android asks the user.
 */
object Installer {
    const val ACTION_STATUS = "com.shabbirashab.takzo.INSTALL_STATUS"

    fun versionCode(c: Context): Long {
        val info = c.packageManager.getPackageInfo(c.packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else @Suppress("DEPRECATION") info.versionCode.toLong()
    }

    fun versionName(c: Context): String = c.packageManager.getPackageInfo(c.packageName, 0).versionName ?: ""

    private fun certs(info: PackageInfo?): Set<String> {
        if (info == null) return emptySet()
        val sigs = if (Build.VERSION.SDK_INT >= 28) {
            val s = info.signingInfo ?: return emptySet()
            if (s.hasMultipleSigners()) s.apkContentsSigners else s.signingCertificateHistory
        } else @Suppress("DEPRECATION") info.signatures
        val md = MessageDigest.getInstance("SHA-256")
        return sigs?.map { md.digest(it.toByteArray()).joinToString("") { b -> "%02x".format(b) } }?.toSet() ?: emptySet()
    }

    private fun flags() = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else @Suppress("DEPRECATION") PackageManager.GET_SIGNATURES

    /** Null when the APK is safe to install, otherwise the reason. Deletes a bad file. */
    fun check(c: Context, apk: File): String? {
        val pm = c.packageManager
        val theirs = pm.getPackageArchiveInfo(apk.path, flags())
        val reason = when {
            theirs == null -> "not_an_app"
            theirs.packageName != c.packageName -> "other_app"
            (if (Build.VERSION.SDK_INT >= 28) theirs.longVersionCode else @Suppress("DEPRECATION") theirs.versionCode.toLong()) <= versionCode(c) -> "not_newer"
            certs(theirs).isEmpty() || certs(theirs).intersect(certs(pm.getPackageInfo(c.packageName, flags()))).isEmpty() -> "other_key"
            else -> null
        }
        if (reason != null) apk.delete()
        return reason
    }

    /** Starts the install. The result arrives in [StatusReceiver]. */
    fun install(c: Context, apk: File) {
        val pi = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(c.packageName)
            if (Build.VERSION.SDK_INT >= 31) setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val id = pi.createSession(params)
        pi.openSession(id).use { s ->
            apk.inputStream().use { input -> s.openWrite("takzo.apk", 0, apk.length()).use { out -> input.copyTo(out); s.fsync(out) } }
            val intent = Intent(c, StatusReceiver::class.java).setAction(ACTION_STATUS)
            val sender = PendingIntent.getBroadcast(c, id, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0))
            s.commit(sender.intentSender)
        }
    }

    class StatusReceiver : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            when (i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                    // Android wants the user to say yes.
                    @Suppress("DEPRECATION")
                    val confirm = i.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                    confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    c.startActivity(confirm)
                }
                PackageInstaller.STATUS_SUCCESS -> Unit // The new version starts; the app is replaced.
                else -> Notifier.show(c, 2302, Notifier.UPDATES, "Update not installed",
                    "Android did not install the update. Your expenses are safe. Try again from Settings → App update.", "/settings/update")
            }
        }
    }
}
