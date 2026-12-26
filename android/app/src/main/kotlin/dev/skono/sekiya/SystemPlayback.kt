package dev.skono.sekiya

import android.app.PictureInPictureParams
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.PowerManager
import android.util.Rational
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

internal class SystemPlayback(private val activity: MainActivity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "dev.skono.sekiya/system_playback")
    private val audio = activity.getSystemService(AudioManager::class.java)
    private val power = activity.getSystemService(PowerManager::class.java)
    private val canPip = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        "tv" !in activity.packageName.split('.') &&
        activity.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
    private var auto = false
    private var pip = false
    private var ratio = 0.0
    private var serial = 0
    private var session: MediaSession? = null
    private var previous: MediaInfo? = null
    private var focused = false
    private var listening = false
    private var background = false
    private var service = false
    private val serviceIntent = Intent(activity, PlaybackService::class.java)

    private val focusListener = AudioManager.OnAudioFocusChangeListener {
        if (it < 0) command("pause")
    }
    private val focusRequest = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE).build())
            .setOnAudioFocusChangeListener(focusListener)
            .setWillPauseWhenDucked(true)
            .build()
    } else null

    private val noisy = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) command("pause")
        }
    }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "configure" -> {
                    reset()
                    result.success(canPip)
                }
                "update" -> {
                    try {
                        result.success(update(call.arguments as Map<*, *>))
                    } catch (error: RuntimeException) {
                        android.util.Log.w("Sekiya", "Media session unavailable", error)
                        reset()
                        result.success(false)
                    }
                }
                "enterPip" -> result.success(enter((call.arguments as Number).toDouble()))
                "dispose" -> {
                    reset()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun command(action: String, position: Long = 0) {
        channel.invokeMethod("command", mapOf(
            "session" to serial, "action" to action, "position" to position))
    }

    fun onLeave() {
        if (auto && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) enter(ratio)
    }

    fun onPip(value: Boolean) {
        pip = value
        channel.invokeMethod("pipChanged", value)
    }

    fun onStop() {
        if (!pip) return
        if (power.isInteractive) {
            // Swiping away the system window must also stop background audio.
            command("stop")
        } else if (!background) {
            // The PiP flag can remain set while its window is hidden by the lock screen.
            command("pause")
        }
    }

    private fun params(aspect: Double, automatic: Boolean): PictureInPictureParams {
        val scaled = (aspect.coerceIn(0.42, 2.38) * 1000).roundToInt()
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(scaled, 1000))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(automatic).setSeamlessResizeEnabled(true)
        }
        return builder.build()
    }

    private fun enter(aspect: Double): Boolean {
        if (!canPip || aspect <= 0 || !aspect.isFinite() || activity.isFinishing) return false
        return try {
            activity.enterPictureInPictureMode(params(aspect, auto))
        } catch (error: RuntimeException) {
            android.util.Log.w("Sekiya", "Picture-in-picture denied", error)
            false
        }
    }

    private fun configurePip(enabled: Boolean, aspect: Double) {
        if (!canPip || (enabled == auto && aspect == ratio)) return
        auto = enabled
        ratio = aspect
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S || pip) {
            try {
                activity.setPictureInPictureParams(params(if (aspect > 0) aspect else 16.0 / 9, auto))
            } catch (error: RuntimeException) {
                android.util.Log.w("Sekiya", "Cannot update picture-in-picture", error)
            }
        }
    }

    private fun createSession(id: Int): MediaSession {
        val media = MediaSession(activity, "Sekiya")
        media.setCallback(object : MediaSession.Callback() {
            private fun dispatch(action: String, position: Long = 0) {
                if (session === media && serial == id) command(action, position)
            }
            override fun onPlay() = dispatch("play")
            override fun onPause() = dispatch("pause")
            override fun onStop() = dispatch("stop")
            override fun onSeekTo(pos: Long) = dispatch("seek", pos)
        })
        media.setSessionActivity(PlaybackService.openApp(activity))
        media.isActive = true
        session = media
        return media
    }

    @Suppress("DEPRECATION")
    private fun sound(playing: Boolean, mpv: Boolean) {
        if (playing != listening) {
            if (playing) {
                ContextCompat.registerReceiver(activity, noisy,
                    IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY),
                    ContextCompat.RECEIVER_NOT_EXPORTED)
            } else {
                activity.unregisterReceiver(noisy)
            }
            listening = playing
        }
        // ExoPlayer manages its own audio focus. Request it here only for MPV.
        if (focused == (playing && mpv)) return
        if (focused) {
            if (Build.VERSION.SDK_INT >= 26) audio.abandonAudioFocusRequest(focusRequest!!)
            else audio.abandonAudioFocus(focusListener)
            focused = false
        } else {
            val result = if (Build.VERSION.SDK_INT >= 26) audio.requestAudioFocus(focusRequest!!)
                else audio.requestAudioFocus(focusListener, AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN)
            focused = result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            if (!focused) command("pause")
        }
    }

    private fun update(args: Map<*, *>): Boolean {
        val id = (args["session"] as Number).toInt()
        if (serial != id) {
            reset()
            serial = id
        }
        if (args["active"] != true) {
            reset()
            return true
        }
        val playing = args["playing"] == true
        val loading = args["loading"] == true
        // A pending play request still needs the foreground service and wake lock.
        val ongoing = playing || loading
        val duration = (args["duration"] as Number).toLong()
        val position = (args["position"] as Number).toLong()
        val rate = (args["rate"] as Number).toFloat()
        val info = MediaInfo(args["title"] as String, args["artist"] as String, ongoing, duration)
        configurePip(args["auto"] == true, (args["ratio"] as Number).toDouble())
        background = args["background"] == true
        val media = session ?: createSession(serial)
        if (info != previous) {
            val metadata = MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, info.title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, info.artist)
            if (duration > 0) metadata.putLong(MediaMetadata.METADATA_KEY_DURATION, duration)
            media.setMetadata(metadata.build())
        }
        var actions = PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY or PlaybackState.ACTION_STOP
        if (duration > 0) actions = actions or PlaybackState.ACTION_SEEK_TO
        val state = when {
            loading -> PlaybackState.STATE_BUFFERING
            playing -> PlaybackState.STATE_PLAYING
            else -> PlaybackState.STATE_PAUSED
        }
        media.setPlaybackState(PlaybackState.Builder().setActions(actions)
            .setState(state, position, if (playing && !loading) rate else 0f).build())
        media.isActive = playing || pip || (background && (ongoing || service))
        if (background && (ongoing || service)) {
            if (!service || info != previous) {
                serviceIntent.putExtra("token", media.sessionToken)
                    .putExtra("session", serial)
                    .putExtra("title", info.title).putExtra("artist", info.artist)
                    .putExtra("ongoing", ongoing)
                if (!service) ContextCompat.startForegroundService(activity, serviceIntent)
                else activity.startService(serviceIntent)
                service = true
            }
        } else stopService()
        previous = info
        // During reconnect the old decoder is gone. Keep its focus until the
        // next decoder takes over or the listener explicitly pauses.
        sound(ongoing, args["mpv"] == true || (loading && focused))
        return true
    }

    private fun stopService() {
        if (service) activity.stopService(serviceIntent)
        service = false
    }

    private fun reset() {
        stopService()
        sound(false, false)
        session?.release()
        session = null
        previous = null
        configurePip(false, 0.0)
    }

    fun dispose() {
        reset()
        channel.setMethodCallHandler(null)
    }

    private data class MediaInfo(val title: String, val artist: String, val ongoing: Boolean, val duration: Long)
}
