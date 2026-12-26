package dev.skono.sekiya

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.session.MediaController
import android.media.session.MediaSession
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.content.IntentCompat

/** The active Flutter decoder stays in the same process. No second player is opened. */
class PlaybackService : Service() {
    companion object {
        private const val CHANNEL = "media_playback"
        private const val NOTIFICATION = 227
        private const val FLAGS = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT

        fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }, FLAGS
        )
    }

    private val handler = Handler(Looper.getMainLooper())
    private var controller: MediaController? = null
    private var serial = 0
    private val wake by lazy {
        getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Sekiya:Playback")
            .apply { setReferenceCounted(false) }
    }
    private val stopIdle = Runnable { controller?.transportControls?.stop() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, getString(R.string.playback), NotificationManager.IMPORTANCE_LOW)
            )
        }
    }

    private fun action(name: String, icon: Int, label: Int): Notification.Action {
        val intent = Intent(this, PlaybackService::class.java).setAction(name).putExtra("session", serial)
        val pending = PendingIntent.getService(this, serial, intent, FLAGS)
        return Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(this, icon),
            getString(label), pending).build()
    }

    @Suppress("DEPRECATION")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val token = intent?.let { IntentCompat.getParcelableExtra(it, "token", MediaSession.Token::class.java) }
        if (token == null) {
            val controls = controller?.transportControls
            if (controls == null) {
                stopSelf(startId)
                return START_NOT_STICKY
            }
            if (intent?.getIntExtra("session", -1) != serial) return START_NOT_STICKY
            when (intent.action) {
                "play" -> controls.play()
                "pause" -> controls.pause()
                "stop" -> controls.stop()
            }
            return START_NOT_STICKY
        }
        val ongoing = intent.getBooleanExtra("ongoing", false)
        serial = intent.getIntExtra("session", 0)
        controller = MediaController(this, token)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL)
            else Notification.Builder(this)
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        val notification = builder
            .setSmallIcon(R.drawable.playback_notification)
            .setContentTitle(intent.getStringExtra("title"))
            .setContentText(intent.getStringExtra("artist"))
            .setContentIntent(openApp(this))
            .setShowWhen(false)
            .setOngoing(ongoing)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setStyle(Notification.MediaStyle().setMediaSession(token).setShowActionsInCompactView(0, 1))
            .addAction(if (ongoing) action("pause", android.R.drawable.ic_media_pause, R.string.pause)
                else action("play", android.R.drawable.ic_media_play, R.string.play))
            .addAction(action("stop", android.R.drawable.ic_menu_close_clear_cancel, R.string.stop))
            .build()
        try {
            startForeground(NOTIFICATION, notification)
        } catch (error: RuntimeException) {
            android.util.Log.w("Sekiya", "Cannot start media playback service", error)
            controller?.transportControls?.stop()
            stopSelf(startId)
            return START_NOT_STICKY
        }
        handler.removeCallbacks(stopIdle)
        if (ongoing) {
            if (!wake.isHeld) wake.acquire()
        } else {
            if (wake.isHeld) wake.release()
            handler.postDelayed(stopIdle, 5 * 60_000L)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(stopIdle)
        controller = null
        if (wake.isHeld) wake.release()
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
