package tw.benxiao.mazda3_cockpit

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.Icon
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import java.io.ByteArrayOutputStream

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

object NavGuidanceStore {
    @Volatile
    var snapshot: Map<String, Any?> = idle(
        permissionGranted = false,
        message = "尚未讀取導航通知",
    )

    fun idle(permissionGranted: Boolean, message: String): Map<String, Any?> {
        return mapOf(
            "active" to false,
            "permissionGranted" to permissionGranted,
            "packageName" to "",
            "appName" to "",
            "title" to "",
            "text" to "",
            "subText" to "",
            "bigText" to "",
            "detail" to "",
            "message" to message,
            "iconPng" to null,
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
        NavGuidanceStore.snapshot = NavGuidanceStore.idle(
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
                NavGuidanceStore.snapshot = NavGuidanceStore.idle(
                    permissionGranted = false,
                    message = "要顯示導航指引，請開啟通知存取權限",
                )
                return
            }

            val listener = instance
            if (listener == null) {
                MediaSessionStore.snapshot = MediaSessionStore.emptySnapshot(
                    permissionGranted = true,
                    message = "通知存取已開啟，正在等待系統連線",
                )
                NavGuidanceStore.snapshot = NavGuidanceStore.idle(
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
            updateNav(context, notifications)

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

        private val knownNavPackages = setOf(
            "com.google.android.apps.maps",
            "com.kingwaytek.naviking",
            "com.kingwaytek.naviking.telemetrics",
            "com.kingwaytek.naviking.std",
        )

        private fun updateNav(context: Context, notifications: List<StatusBarNotification>) {
            var best: StatusBarNotification? = null
            for (sbn in notifications) {
                if (!looksLikeNavigation(context, sbn)) {
                    continue
                }
                if (best == null || sbn.postTime >= best.postTime) {
                    best = sbn
                }
            }
            if (best == null) {
                NavGuidanceStore.snapshot = NavGuidanceStore.idle(
                    permissionGranted = true,
                    message = "目前沒有進行中的導航",
                )
                return
            }

            val extras = best.notification.extras
            val viewBits = readRemoteViews(context, best)
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
                .ifBlank { viewBits.texts.firstOrNull().orEmpty() }
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
                .ifBlank { viewBits.texts.getOrNull(1).orEmpty() }
            val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString().orEmpty()
            val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty()
                .ifBlank { viewBits.texts.drop(2).joinToString(" · ") }
            val appName = try {
                val info = context.packageManager.getApplicationInfo(best.packageName, 0)
                context.packageManager.getApplicationLabel(info).toString()
            } catch (_: Exception) {
                best.packageName
            }
            val icon = viewBits.icon ?: largeIconBitmap(context, best.notification)
            NavGuidanceStore.snapshot = mapOf(
                "active" to true,
                "permissionGranted" to true,
                "packageName" to best.packageName,
                "appName" to appName,
                "title" to title,
                "text" to text,
                "subText" to subText,
                "bigText" to bigText,
                "detail" to listOf(title, text, subText).filter { it.isNotBlank() }.joinToString(" · "),
                "message" to "導航中",
                "iconPng" to icon?.let { pngBytes(it) },
            )
        }

        private fun looksLikeNavigation(context: Context, sbn: StatusBarNotification): Boolean {
            val notification = sbn.notification
            if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) {
                return false
            }
            val packageName = sbn.packageName
            val known = knownNavPackages.contains(packageName) ||
                packageName.contains("kingwaytek") ||
                packageName.contains("naviking")
            val categoryNav = notification.category == Notification.CATEGORY_NAVIGATION
            val ongoing = notification.flags and Notification.FLAG_ONGOING_EVENT != 0
            val extras = notification.extras
            val blob = listOf(
                extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty(),
                extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty(),
            ).joinToString(" ")
            val navText = blob.contains("轉") ||
                blob.contains("公尺") ||
                blob.contains("公里") ||
                blob.contains("km", ignoreCase = true) ||
                blob.contains("抵達")
            if (known && (categoryNav || ongoing || navText)) {
                return true
            }
            if (categoryNav && ongoing) {
                return true
            }
            if (!ongoing) {
                return false
            }
            val label = try {
                val info = context.packageManager.getApplicationInfo(packageName, 0)
                context.packageManager.getApplicationLabel(info).toString()
            } catch (_: Exception) {
                ""
            }
            return label.contains("導航") ||
                label.contains("地圖") ||
                packageName.contains("maps")
        }

        private data class ViewBits(val texts: List<String>, val icon: Bitmap?)

        private fun readRemoteViews(context: Context, sbn: StatusBarNotification): ViewBits {
            if (Build.VERSION.SDK_INT >= 31) {
                return ViewBits(emptyList(), null)
            }
            val notification = sbn.notification
            val remote = notification.bigContentView ?: notification.contentView
                ?: return ViewBits(emptyList(), null)
            return try {
                val packageContext = context.createPackageContext(
                    sbn.packageName,
                    Context.CONTEXT_IGNORE_SECURITY,
                )
                val root = remote.apply(packageContext, FrameLayout(packageContext))
                val texts = mutableListOf<String>()
                var icon: Bitmap? = null
                fun walk(view: View) {
                    if (view is TextView) {
                        val value = view.text?.toString()?.trim().orEmpty()
                        if (value.isNotEmpty()) {
                            texts.add(value)
                        }
                    }
                    if (view is ImageView && icon == null) {
                        val drawable = view.drawable
                        val bitmap = drawableBitmap(drawable)
                        if (bitmap != null && bitmap.width >= 24 && bitmap.height >= 24) {
                            icon = bitmap
                        }
                    }
                    if (view is ViewGroup) {
                        for (index in 0 until view.childCount) {
                            walk(view.getChildAt(index))
                        }
                    }
                }
                walk(root)
                ViewBits(texts, icon)
            } catch (_: Exception) {
                ViewBits(emptyList(), null)
            }
        }

        private fun largeIconBitmap(context: Context, notification: Notification): Bitmap? {
            val icon: Icon? = if (Build.VERSION.SDK_INT >= 23) {
                notification.getLargeIcon()
            } else {
                null
            }
            if (icon != null) {
                try {
                    return drawableBitmap(icon.loadDrawable(context))
                } catch (_: Exception) {
                    // Fall through to the legacy bitmap extra.
                }
            }
            @Suppress("DEPRECATION")
            return notification.largeIcon
        }

        private fun drawableBitmap(drawable: Drawable?): Bitmap? {
            if (drawable == null) {
                return null
            }
            if (drawable is BitmapDrawable && drawable.bitmap != null) {
                return drawable.bitmap
            }
            val width = drawable.intrinsicWidth.coerceAtLeast(48)
            val height = drawable.intrinsicHeight.coerceAtLeast(48)
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            return bitmap
        }

        private fun pngBytes(source: Bitmap): ByteArray {
            val scaled = if (source.width > 96 || source.height > 96) {
                Bitmap.createScaledBitmap(source, 96, 96, true)
            } else {
                source
            }
            val stream = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.PNG, 90, stream)
            return stream.toByteArray()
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
