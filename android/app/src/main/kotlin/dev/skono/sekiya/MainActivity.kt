package dev.skono.sekiya

import android.content.Intent
import android.content.res.Configuration
import android.media.AudioManager
import android.os.BatteryManager
import android.os.Build
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.OutputStream
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private var playback: SystemPlayback? = null
    private var updates: AppUpdates? = null

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        playback?.onLeave()
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(inPip, config)
        playback?.onPip(inPip)
    }

    override fun onStop() {
        playback?.onStop()
        super.onStop()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        updates?.dispose()
        updates = null
        playback?.dispose()
        playback = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private var fullscreen = false
    private data class Export(
        val result: MethodChannel.Result,
        val write: (OutputStream) -> Unit,
    )
    private var pendingExport: Export? = null

    private fun chooseLocation(
        name: String,
        mime: String,
        result: MethodChannel.Result,
        write: (OutputStream) -> Unit,
    ) {
        if (pendingExport != null) {
            result.error("busy", "A save dialog is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
            putExtra(Intent.EXTRA_TITLE, name)
        }
        pendingExport = Export(result, write)
        try {
            startActivityForResult(intent, SAVE_DOCUMENT)
        } catch (error: RuntimeException) {
            pendingExport = null
            result.error("unavailable", "Cannot open the system file picker", null)
        }
    }

    @Deprecated("FlutterActivity forwards activity results through this callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_DOCUMENT) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (result, write) = pendingExport ?: return
        pendingExport = null
        val target = data?.data
        if (resultCode != RESULT_OK || target == null) {
            result.success(false)
            return
        }
        kotlin.concurrent.thread(name = "Sekiya-export") {
            try {
                checkNotNull(contentResolver.openOutputStream(target, "wt")).use(write)
                result.success(true)
            } catch (error: Exception) {
                result.error("save_failed", "Unable to write the selected document", null)
            }
        }
    }

    private companion object {
        const val SAVE_DOCUMENT = 0x5217
    }

    private fun setPlayerBars(hidden: Boolean) {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        val bars = WindowInsetsCompat.Type.systemBars()
        if (hidden) {
            controller.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller.hide(bars)
        } else {
            controller.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_DEFAULT
            controller.show(bars)
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && fullscreen) setPlayerBars(true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        playback = SystemPlayback(this, flutterEngine.dartExecutor.binaryMessenger)
        updates = AppUpdates(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.skono.sekiya/player")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "fullscreen" -> {
                        fullscreen = call.arguments == true
                        setPlayerBars(fullscreen)
                        result.success(null)
                    }
                    "battery" -> {
                        val battery = getSystemService(BATTERY_SERVICE) as? BatteryManager
                        val level = battery?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                        result.success(level?.takeIf { it in 0..100 })
                    }
                    "saveFrame" -> {
                        val name = call.argument<String>("name")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (name == null || bytes == null || bytes.isEmpty()) {
                            result.error("invalid_frame", "Missing video frame", null)
                        } else {
                            chooseLocation(name, "image/jpeg", result) { it.write(bytes) }
                        }
                    }
                    "saveImage" -> {
                        val name = call.argument<String>("name")
                        val bytes = call.argument<ByteArray>("bytes")
                        val mime = call.argument<String>("mime")
                        if (name == null || bytes == null || bytes.isEmpty() ||
                            bytes.size > 24 * 1024 * 1024 ||
                            mime == null || mime !in setOf("image/jpeg", "image/png", "image/gif", "image/webp")
                        ) {
                            result.error("invalid_image", "Missing or unsupported image", null)
                        } else {
                            chooseLocation(name, mime, result) { it.write(bytes) }
                        }
                    }
                    "saveVideo" -> {
                        val name = call.argument<String>("name")
                        val id = call.argument<String>("id")
                        val owner = call.argument<String>("owner")
                        val size = call.argument<Number>("bytes")?.toLong() ?: 0L
                        if (name == null || id == null || !id.matches(Regex("[0-9]+")) ||
                            owner == null || !owner.matches(Regex("guest|[0-9]+")) || size <= 0
                        ) {
                            result.error("invalid_video", "Missing download", null)
                        } else {
                            chooseLocation(name, "video/mp4", result) { output ->
                                // Receive identifiers, never a caller-selected source path.
                                val source = File(filesDir.canonicalFile, "offline/$owner/$id.mp4")
                                check(source == source.canonicalFile && source.isFile && source.length() == size)
                                source.inputStream().use { input ->
                                    check(input.copyTo(output, 128 * 1024) == size)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        val audio = applicationContext.getSystemService(AUDIO_SERVICE) as AudioManager
        val stream = AudioManager.STREAM_MUSIC
        volumeControlStream = stream
        var base = 0
        var previous = 0
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.skono.sekiya/media_volume")
            .setMethodCallHandler { call, result ->
                if (call.method != "slide") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val delta = call.argument<Double>("delta")
                if (delta == null || !delta.isFinite() || audio.isVolumeFixed) {
                    result.error("unavailable", "Media volume is fixed", null)
                    return@setMethodCallHandler
                }
                try {
                    val min = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        audio.getStreamMinVolume(stream)
                    } else 0
                    val max = audio.getStreamMaxVolume(stream)
                    if (call.argument<Boolean>("start") == true) {
                        base = audio.getStreamVolume(stream)
                        previous = base
                    }
                    val level = (base + delta * (max - min)).roundToInt().coerceIn(min, max)
                    if (level != previous) {
                        audio.setStreamVolume(stream, level, 0)
                        previous = level
                    }
                    val actual = audio.getStreamVolume(stream)
                    result.success((actual - min).toDouble() / (max - min).coerceAtLeast(1))
                } catch (error: SecurityException) {
                    result.error("denied", "System denied volume adjustment", null)
                }
            }
    }
}
