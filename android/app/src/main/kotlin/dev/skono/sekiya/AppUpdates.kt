package dev.skono.sekiya

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.zip.ZipFile

internal class AppUpdates(private val activity: MainActivity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "dev.skono.sekiya/updates")
    private val worker = Executors.newSingleThreadExecutor()
    private val pm = activity.packageManager
    private val id = activity.packageName
    private val installedAbi by lazy { abi(File(activity.applicationInfo.sourceDir)) }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> worker.execute {
                    try {
                        val info = pm.getPackageInfo(id, 0)
                        result.success(mapOf(
                            "version" to info.versionName,
                            "tv" to ("tv" in id.split('.')),
                            "abi" to installedAbi,
                        ))
                    } catch (error: Exception) {
                        result.error("unavailable", "Cannot read installed APK", null)
                    }
                }
                "verify", "install" -> worker.execute { checkPackage(call, result) }
                "permission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        open(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:$id")), result)
                    } else {
                        result.error("unavailable", "Unknown sources settings unavailable", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdownNow()
    }

    // The device CPU does not tell us if the installed build is universal or split.
    private fun abi(apk: File): String = ZipFile(apk).use { zip ->
        val supported = listOf("armeabi-v7a", "arm64-v8a", "x86_64")
        val found = supported.filter { zip.getEntry("lib/$it/libflutter.so") != null }
        if (found == supported) "universal" else found.single()
    }

    private fun sha256(apk: File): String {
        val hash = MessageDigest.getInstance("SHA-256")
        apk.inputStream().use { input ->
            val chunk = ByteArray(128 * 1024)
            while (true) {
                val read = input.read(chunk)
                if (read < 0) break
                hash.update(chunk, 0, read)
            }
        }
        return hash.digest().joinToString("") { "%02x".format(it) }
    }

    @Suppress("DEPRECATION")
    private fun signers(info: PackageInfo) =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners.orEmpty().toSet()
        } else info.signatures.orEmpty().toSet()

    @Suppress("DEPRECATION")
    private fun validate(apk: File, version: String) {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else PackageManager.GET_SIGNATURES
        val current = pm.getPackageInfo(id, flags)
        val candidate = checkNotNull(pm.getPackageArchiveInfo(apk.path, flags))
        check(candidate.packageName == id && candidate.versionName == version)
        check(PackageInfoCompat.getLongVersionCode(candidate) >
            PackageInfoCompat.getLongVersionCode(current))
        val trusted = signers(current)
        check(trusted.isNotEmpty() && trusted == signers(candidate))
        check(abi(apk) == installedAbi)
    }

    private fun checkPackage(call: MethodCall, result: MethodChannel.Result) {
        val digest = call.argument<String>("digest")
        val version = call.argument<String>("version")
        val size = call.argument<Number>("size")?.toLong() ?: 0L
        if (digest == null || !digest.matches(Regex("[0-9a-f]{64}")) ||
            version.isNullOrBlank() || size !in 1..536870912L
        ) {
            result.error("invalid", "Invalid package metadata", null)
            return
        }
        val apk = try {
            val file = File(activity.cacheDir.canonicalFile, "updates/$digest.apk")
            check(file == file.canonicalFile && file.isFile)
            try {
                check(file.length() == size && sha256(file) == digest)
                validate(file, version)
            } catch (error: Exception) {
                file.delete()
                throw error
            }
            file
        } catch (error: Exception) {
            result.error("invalid", "Update verification failed", null)
            return
        }
        if (call.method == "verify") {
            result.success("verified")
            return
        }
        activity.runOnUiThread {
            if (worker.isShutdown || activity.isFinishing || activity.isDestroyed) {
                result.error("unavailable", "Activity closed", null)
                return@runOnUiThread
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    !pm.canRequestPackageInstalls()
                ) {
                    result.success("permission")
                    return@runOnUiThread
                }
                val uri = FileProvider.getUriForFile(activity, "$id.updates", apk)
                open(Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }, result)
            } catch (error: RuntimeException) {
                result.error("unavailable", "Installer unavailable", null)
            }
        }
    }

    private fun open(intent: Intent, result: MethodChannel.Result) {
        try {
            activity.startActivity(intent)
            result.success("opened")
        } catch (error: RuntimeException) {
            result.error("unavailable", "Cannot open system screen", null)
        }
    }
}
