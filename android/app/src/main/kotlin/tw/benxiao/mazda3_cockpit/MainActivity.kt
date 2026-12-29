package tw.benxiao.mazda3_cockpit

import android.Manifest
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.media.AudioManager
import android.media.ToneGenerator
import java.io.ByteArrayOutputStream
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File
import android.view.KeyEvent
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "tw.benxiao.mazda3_cockpit/native"
    private val eventChannelName = "tw.benxiao.mazda3_cockpit/bluetooth"

    private var eventSink: EventChannel.EventSink? = null
    private var discoveryReceiver: BroadcastReceiver? = null
    private var stateReceiver: BroadcastReceiver? = null
    private var a2dp: BluetoothA2dp? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "androidSdkInt" -> result.success(Build.VERSION.SDK_INT)
                        "bluetoothStatus" -> result.success(bluetoothStatus())
                        "bondedDevices" -> result.success(bondedDevices())
                        "startDiscovery" -> {
                            startDiscovery()
                            result.success(null)
                        }
                        "stopDiscovery" -> {
                            adapter()?.cancelDiscovery()
                            result.success(null)
                        }
                        "pairDevice" -> {
                            val address = call.argument<String>("address") ?: ""
                            result.success(pairDevice(address))
                        }
                        "connectDevice" -> {
                            val address = call.argument<String>("address") ?: ""
                            result.success(connectDevice(address))
                        }
                        "openBluetoothSettings" -> {
                            startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                            result.success(null)
                        }
                        "launchableApps" -> result.success(launchableApps())
                        "isPackageInstalled" -> {
                            val packageName = call.argument<String>("packageName") ?: ""
                            result.success(isPackageInstalled(packageName))
                        }
                        "launchPackage" -> {
                            val packageName = call.argument<String>("packageName") ?: ""
                            result.success(launchPackage(packageName))
                        }
                        "openUrlInPackage" -> {
                            val url = call.argument<String>("url") ?: ""
                            val packageName = call.argument<String>("packageName") ?: ""
                            result.success(openUrlInPackage(url, packageName))
                        }
                        "bringToFront" -> {
                            bringToFront()
                            result.success(null)
                        }
                        "playWarningTone" -> {
                            playWarningTone()
                            result.success(null)
                        }
                        "openNavigation" -> {
                            val lat = call.argument<Double>("latitude")
                            val lon = call.argument<Double>("longitude")
                            result.success(openNavigation(lat, lon))
                        }
                        "mediaStatus" -> {
                            MediaNotificationListener.refresh(this)
                            result.success(MediaSessionStore.snapshot)
                        }
                        "navGuidance" -> {
                            MediaNotificationListener.refresh(this)
                            result.success(NavGuidanceStore.snapshot)
                        }
                        "mediaControl" -> {
                            val action = call.argument<String>("action") ?: ""
                            result.success(mediaControl(action))
                        }
                        "openNotificationAccessSettings" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                            result.success(null)
                        }
                        "appVersionInfo" -> result.success(appVersionInfo())
                        "canInstallPackages" -> result.success(canInstallPackages())
                        "openInstallPermissionSettings" -> {
                            openInstallPermissionSettings()
                            result.success(null)
                        }
                        "verifyAndInstallApk" -> {
                            val path = call.argument<String>("path") ?: ""
                            result.success(verifyAndInstallApk(path))
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("native_error", error.message, null)
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    registerStateReceiver()
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        adapter()?.getProfileProxy(this, object : BluetoothProfile.ServiceListener {
            override fun onServiceConnected(profile: Int, proxy: BluetoothProfile?) {
                if (profile == BluetoothProfile.A2DP) {
                    a2dp = proxy as? BluetoothA2dp
                }
            }

            override fun onServiceDisconnected(profile: Int) {
                if (profile == BluetoothProfile.A2DP) {
                    a2dp = null
                }
            }
        }, BluetoothProfile.A2DP)
    }

    override fun onDestroy() {
        unregisterDiscoveryReceiver()
        stateReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        super.onDestroy()
    }

    private fun adapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter ?: BluetoothAdapter.getDefaultAdapter()
    }

    private fun bluetoothStatus(): Map<String, Any?> {
        val adapter = adapter()
        if (adapter == null) {
            return mapOf(
                "available" to false,
                "enabled" to false,
                "message" to "這台車機沒有藍牙硬體",
            )
        }
        if (!hasBluetoothPermission()) {
            return mapOf(
                "available" to true,
                "enabled" to adapter.isEnabled,
                "message" to "尚未授予藍牙權限",
            )
        }
        return mapOf(
            "available" to true,
            "enabled" to adapter.isEnabled,
            "message" to if (adapter.isEnabled) "藍牙已開啟" else "藍牙已關閉",
        )
    }

    private fun bondedDevices(): List<Map<String, Any?>> {
        val adapter = adapter() ?: return emptyList()
        if (!hasBluetoothPermission()) {
            return emptyList()
        }
        val connected = connectedAddresses()
        return adapter.bondedDevices?.map { device ->
            mapOf(
                "name" to (device.name ?: "未命名裝置"),
                "address" to device.address,
                "bonded" to true,
                "connected" to connected.contains(device.address),
            )
        } ?: emptyList()
    }

    private fun connectedAddresses(): Set<String> {
        val profile = a2dp ?: return emptySet()
        return try {
            profile.connectedDevices.map { it.address }.toSet()
        } catch (_: Exception) {
            emptySet()
        }
    }

    private fun startDiscovery() {
        val adapter = adapter() ?: throw IllegalStateException("這台車機沒有藍牙硬體")
        if (!adapter.isEnabled) {
            throw IllegalStateException("請先開啟藍牙")
        }
        if (Build.VERSION.SDK_INT >= 23 &&
            checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED
        ) {
            throw IllegalStateException("搜尋附近藍牙裝置需要定位權限")
        }
        registerDiscoveryReceiver()
        adapter.cancelDiscovery()
        adapter.startDiscovery()
    }

    private fun pairDevice(address: String): Boolean {
        val device = adapter()?.getRemoteDevice(address) ?: return false
        return device.createBond()
    }

    private fun connectDevice(address: String): String {
        val device = adapter()?.getRemoteDevice(address)
            ?: return "找不到這個藍牙裝置"
        val profile = a2dp
        if (profile != null) {
            try {
                val method = profile.javaClass.getMethod("connect", BluetoothDevice::class.java)
                val ok = method.invoke(profile, device) as? Boolean ?: false
                if (ok) {
                    return "已送出連線要求"
                }
            } catch (_: Exception) {
                // Hidden A2DP connect is not available on every Android 9 head unit.
            }
        }
        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
        return "這台車機無法直接連線，已打開系統藍牙設定"
    }

    private fun launchableApps(): List<Map<String, Any?>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = packageManager.queryIntentActivities(intent, 0)
        return resolved.mapNotNull { info ->
            val packageName = info.activityInfo?.packageName ?: return@mapNotNull null
            if (packageName == this.packageName) {
                return@mapNotNull null
            }
            val label = info.loadLabel(packageManager)?.toString() ?: packageName
            mapOf(
                "packageName" to packageName,
                "label" to label,
                "iconPng" to appIconPng(packageName),
            )
        }.distinctBy { it["packageName"] }.sortedBy { it["label"] as? String ?: "" }
    }

    private fun appIconPng(packageName: String): ByteArray? {
        return try {
            val drawable = packageManager.getApplicationIcon(packageName)
            val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
                drawable.bitmap
            } else {
                val width = if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth else 96
                val height = if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight else 96
                val created = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(created)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                created
            }
            val scaled = Bitmap.createScaledBitmap(bitmap, 96, 96, true)
            val stream = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private fun playWarningTone() {
        try {
            val tone = ToneGenerator(AudioManager.STREAM_MUSIC, 80)
            tone.startTone(ToneGenerator.TONE_PROP_BEEP, 220)
            android.os.Handler(mainLooper).postDelayed({
                try {
                    tone.release()
                } catch (_: Exception) {
                }
            }, 400)
        } catch (_: Exception) {
            // Some head units cannot allocate a tone generator.
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun launchPackage(packageName: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }

    private fun openUrlInPackage(url: String, packageName: String): Boolean {
        if (!isPackageInstalled(packageName)) {
            return false
        }
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        intent.setPackage(packageName)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openNavigation(latitude: Double?, longitude: Double?): Boolean {
        val intents = mutableListOf<Intent>()
        if (latitude != null && longitude != null) {
            intents.add(Intent(Intent.ACTION_VIEW, Uri.parse("google.navigation:q=$latitude,$longitude")))
            intents.add(Intent(Intent.ACTION_VIEW, Uri.parse("geo:$latitude,$longitude?q=$latitude,$longitude")))
            intents.add(
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://www.google.com/maps/search/?api=1&query=$latitude,$longitude"),
                ),
            )
        } else {
            intents.add(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0")))
            intents.add(Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/maps")))
        }
        for (intent in intents) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Try the next maps intent if this head unit cannot handle it.
            }
        }
        return false
    }

    private fun mediaControl(action: String): Boolean {
        MediaNotificationListener.refresh(this)
        val controller = MediaSessionStore.controller
        if (controller != null) {
            try {
                when (action) {
                    "playPause" -> {
                        val playing = MediaSessionStore.snapshot["isPlaying"] == true
                        if (playing) {
                            controller.transportControls.pause()
                        } else {
                            controller.transportControls.play()
                        }
                    }
                    "play" -> controller.transportControls.play()
                    "pause" -> controller.transportControls.pause()
                    "next" -> controller.transportControls.skipToNext()
                    "previous" -> controller.transportControls.skipToPrevious()
                    else -> return false
                }
                return true
            } catch (_: Exception) {
                // Fall through to media key events.
            }
        }
        val keyCode = when (action) {
            "playPause" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "play" -> KeyEvent.KEYCODE_MEDIA_PLAY
            "pause" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return false
        }
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        return true
    }

    private fun appVersionInfo(): Map<String, Any> {
        val info = packageManager.getPackageInfo(packageName, 0)
        val versionCode = if (Build.VERSION.SDK_INT >= 28) {
            info.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            info.versionCode
        }
        return mapOf(
            "versionCode" to versionCode,
            "versionName" to (info.versionName ?: ""),
        )
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= 26) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT >= 26) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
            startActivity(intent)
        }
    }

    private fun verifyAndInstallApk(path: String): Map<String, Any?> {
        val file = File(path)
        if (!file.exists()) {
            return mapOf("ok" to false, "message" to "找不到下載的更新檔")
        }
        val archive = readArchiveInfo(path)
            ?: return mapOf("ok" to false, "message" to "更新檔不是有效的 APK")
        archive.applicationInfo?.sourceDir = path
        archive.applicationInfo?.publicSourceDir = path
        if (archive.packageName != packageName) {
            return mapOf("ok" to false, "message" to "更新檔的應用程式識別碼不符")
        }
        val archiveCode = if (Build.VERSION.SDK_INT >= 28) {
            archive.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            archive.versionCode
        }
        val current = appVersionInfo()["versionCode"] as Int
        if (archiveCode <= current) {
            return mapOf("ok" to false, "message" to "下載的版本沒有比較新")
        }
        val currentInfo = try {
            packageManager.getPackageInfo(packageName, signingFlags())
        } catch (_: Exception) {
            null
        }
        val archiveHashes = archiveSignerHashes(path, archive)
        val currentHashes = if (currentInfo != null) signerHashes(currentInfo) else emptySet()
        if (ApkSignatures.compare(archiveHashes, currentHashes) == SignatureDecision.MISMATCH) {
            return mapOf("ok" to false, "message" to "更新檔簽章與目前安裝的版本不同")
        }
        if (!canInstallPackages()) {
            openInstallPermissionSettings()
            return mapOf("ok" to false, "message" to "請先允許這個 App 安裝更新，然後再檢查一次")
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return mapOf("ok" to true, "message" to "請在系統畫面確認安裝更新")
    }

    private fun signingFlags(): Int {
        // Android 9 and 10 collect archive certificates only when GET_SIGNATURES
        // is set. GET_SIGNING_CERTIFICATES alone leaves signingInfo null.
        return if (Build.VERSION.SDK_INT >= 28) {
            PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
    }

    private fun readArchiveInfo(path: String): android.content.pm.PackageInfo? {
        val combined = try {
            packageManager.getPackageArchiveInfo(path, signingFlags())
        } catch (_: Exception) {
            null
        }
        if (combined != null) {
            return combined
        }
        return try {
            @Suppress("DEPRECATION")
            packageManager.getPackageArchiveInfo(path, PackageManager.GET_SIGNATURES)
        } catch (_: Exception) {
            null
        }
    }

    private fun archiveSignerHashes(
        path: String,
        archive: android.content.pm.PackageInfo,
    ): Set<String> {
        val fromPackage = signerHashes(archive)
        if (fromPackage.isNotEmpty()) {
            return fromPackage
        }
        @Suppress("DEPRECATION")
        val legacy = try {
            packageManager.getPackageArchiveInfo(path, PackageManager.GET_SIGNATURES)
        } catch (_: Exception) {
            null
        }
        val fromLegacy = if (legacy != null) signerHashes(legacy) else emptySet()
        if (fromLegacy.isNotEmpty()) {
            return fromLegacy
        }
        return ApkSignatures.hashesFromApkFile(File(path))
    }

    private fun signerHashes(info: android.content.pm.PackageInfo): Set<String> {
        return try {
            val certificates = linkedSetOf<ByteArray>()
            if (Build.VERSION.SDK_INT >= 28) {
                val signingInfo = info.signingInfo
                signingInfo?.apkContentsSigners?.forEach { certificates += it.toByteArray() }
                if (signingInfo != null && !signingInfo.hasMultipleSigners()) {
                    signingInfo.signingCertificateHistory?.forEach { certificates += it.toByteArray() }
                }
            }
            @Suppress("DEPRECATION")
            info.signatures?.forEach { certificates += it.toByteArray() }
            ApkSignatures.hashesFromCertificateBytes(certificates)
        } catch (_: Exception) {
            emptySet()
        }
    }

    private fun bringToFront() {
        val intent = Intent(this, MainActivity::class.java)
        intent.addFlags(
            Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_NEW_TASK,
        )
        startActivity(intent)
    }

    private fun hasBluetoothPermission(): Boolean {
        if (Build.VERSION.SDK_INT < 31) {
            return true
        }
        return checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun registerDiscoveryReceiver() {
        if (discoveryReceiver != null) {
            return
        }
        discoveryReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    BluetoothDevice.ACTION_FOUND -> {
                        val device = if (Build.VERSION.SDK_INT >= 33) {
                            intent.getParcelableExtra(
                                BluetoothDevice.EXTRA_DEVICE,
                                BluetoothDevice::class.java,
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
                        } ?: return
                        val bonded = device.bondState == BluetoothDevice.BOND_BONDED
                        eventSink?.success(
                            mapOf(
                                "type" to "found",
                                "name" to (device.name ?: "未命名裝置"),
                                "address" to device.address,
                                "bonded" to bonded,
                            ),
                        )
                    }
                    BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> {
                        eventSink?.success(mapOf("type" to "discoveryFinished"))
                    }
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(BluetoothDevice.ACTION_FOUND)
            addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED)
        }
        registerReceiver(discoveryReceiver, filter)
    }

    private fun unregisterDiscoveryReceiver() {
        discoveryReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        discoveryReceiver = null
    }

    private fun registerStateReceiver() {
        if (stateReceiver != null) {
            return
        }
        stateReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                eventSink?.success(mapOf("type" to "state"))
            }
        }
        val filter = IntentFilter().apply {
            addAction(BluetoothAdapter.ACTION_STATE_CHANGED)
            addAction(BluetoothDevice.ACTION_BOND_STATE_CHANGED)
            addAction(BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED)
        }
        registerReceiver(stateReceiver, filter)
    }
}
