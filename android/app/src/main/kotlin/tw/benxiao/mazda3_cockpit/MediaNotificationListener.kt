package tw.benxiao.mazda3_cockpit

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

object MediaSessionStore {
    @Volatile
    var controller: MediaController? = null

    @Volatile
    var snapshot: Map<String, Any?> = emptySnapshot(
        permissionGranted = false,
        message = "尚未讀取播放狀態",
    )

    fun emptySnapshot(permissionGranted: Boolean, message: String): Map<String, Any?> {
        return mapOf(
            "permissionGranted" to permissionGranted,
            "hasSession" to false,
            "isPlaying" to false,
            "title" to "",
            "artist" to "",
            "appName" to "",
            "packageName" to "",
            "message" to message,
        )
    }
}

class MediaNotificationListener : NotificationListenerService() {
    override fun onListenerConnected() {
        instance = this
        refresh(this)
    }

    override fun onListenerDisconnected() {
        if (instance === this) {
            instance = null
        }
        MediaSessionStore.controller = null
        MediaSessionStore.snapshot = MediaSessionStore.emptySnapshot(
            permissionGranted = false,
            message = "通知存取已中斷，請重新開啟",
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        refresh(this)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        refresh(this)
    }

    companion object {
        @Volatile
        private var instance: MediaNotificationListener? = null

        fun isEnabled(context: Context): Boolean {
            val enabled = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            val expected = ComponentName(context, MediaNotificationListener::class.java)
            return enabled.split(':').any { item ->
                ComponentName.unflattenFromString(item) == expected
            }
        }

        fun refresh(context: Context) {
            val granted = isEnabled(context)
            if (!granted) {
                MediaSessionStore.controller = null
                MediaSessionStore.snapshot = MediaSessionStore.emptySnapshot(
                    permissionGranted = false,
                    message = "要顯示正在播放的歌曲，請開啟通知存取權限",
                )
                return
            }

            val listener = instance
            if (listener == null) {
                MediaSessionStore.snapshot = MediaSessionStore.emptySnapshot(
                    permissionGranted = true,
                    message = "通知存取已開啟，正在等待系統連線",
                )
                return
            }

            val notifications = try {
                listener.activeNotifications?.toList().orEmpty()
            } catch (_: Exception) {
                emptyList()
            }

            var best: StatusBarNotification? = null
            var bestController: MediaController? = null
            var bestPlaying = false

            for (sbn in notifications) {
                val parsed = parseMedia(context, sbn) ?: continue
                val playing = parsed.second?.playbackState?.state == PlaybackState.STATE_PLAYING
                if (best == null || (playing && !bestPlaying)) {
                    best = sbn
                    bestController = parsed.second
                    bestPlaying = playing
                }
            }

            if (best == null) {
                MediaSessionStore.controller = null
                MediaSessionStore.snapshot = MediaSessionStore.emptySnapshot(
                    permissionGranted = true,
                    message = "目前沒有偵測到正在播放的音樂",
                )
                return
            }

            val extras = best.notification.extras
            val metadata = bestController?.metadata
            val title = metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
                ?: extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
                ?: ""
            val artist = metadata?.getString(MediaMetadata.METADATA_KEY_ARTIST)
                ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
                ?: extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
                ?: ""
            val appName = try {
                val info = context.packageManager.getApplicationInfo(best.packageName, 0)
                context.packageManager.getApplicationLabel(info).toString()
            } catch (_: Exception) {
                best.packageName
            }
            val playing = bestController?.playbackState?.state == PlaybackState.STATE_PLAYING ||
                best.notification.actions?.any { action ->
                    val label = action.title?.toString()?.lowercase().orEmpty()
                    label.contains("pause") || label.contains("暫停")
                } == true

            MediaSessionStore.controller = bestController
            MediaSessionStore.snapshot = mapOf(
                "permissionGranted" to true,
                "hasSession" to true,
                "isPlaying" to playing,
                "title" to title.ifBlank { "未知曲名" },
                "artist" to artist,
                "appName" to appName,
                "packageName" to best.packageName,
                "message" to if (playing) "正在播放" else "已暫停",
            )
        }

        private fun parseMedia(
            context: Context,
            sbn: StatusBarNotification,
        ): Pair<StatusBarNotification, MediaController?>? {
            val notification = sbn.notification
            val extras = notification.extras
            val token = mediaToken(extras)
            val looksLikeMedia = token != null ||
                notification.category == Notification.CATEGORY_TRANSPORT ||
                extras.containsKey(Notification.EXTRA_MEDIA_SESSION)
            if (!looksLikeMedia) {
                return null
            }
            val controller = if (token != null) {
                try {
                    MediaController(context, token)
                } catch (_: Exception) {
                    null
                }
            } else {
                null
            }
            return sbn to controller
        }

        private fun mediaToken(extras: android.os.Bundle): MediaSession.Token? {
            return if (Build.VERSION.SDK_INT >= 33) {
                extras.getParcelable(Notification.EXTRA_MEDIA_SESSION, MediaSession.Token::class.java)
            } else {
                @Suppress("DEPRECATION")
                extras.getParcelable(Notification.EXTRA_MEDIA_SESSION) as? MediaSession.Token
            }
        }
    }
}
