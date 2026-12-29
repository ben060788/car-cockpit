import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fuel/fuel_calculator.dart';
import '../fuel/fuel_charts.dart';
import '../models/models.dart';
import '../nav/nav_guidance.dart';
import '../services/drive_safety.dart';
import '../services/fuel_store.dart';
import '../services/link_parser.dart';
import '../services/link_receiver.dart';
import '../services/location_service.dart';
import '../services/native_bridge.dart';
import '../services/sensor_service.dart';
import '../services/settings_store.dart';
import '../services/speed_warning.dart';
import '../services/trip_computer.dart';
import '../services/update_service.dart';
import '../services/weather_service.dart';
import '../theme/day_night.dart';

const screenshotDemo = bool.fromEnvironment('COCKPIT_SCREENSHOT_DEMO');

class CockpitController extends ChangeNotifier {
  CockpitController({
    NativeBridge? nativeBridge,
    WeatherService? weatherService,
    LocationService? locationService,
    SensorService? sensorService,
    UpdateService? updateService,
  })  : native = nativeBridge ?? NativeBridge(),
        weatherService = weatherService ?? WeatherService(),
        location = locationService ?? LocationService(),
        sensors = sensorService ?? SensorService(),
        updateService = updateService ?? UpdateService();

  final NativeBridge native;
  final WeatherService weatherService;
  final LocationService location;
  final SensorService sensors;
  final UpdateService updateService;

  SettingsStore? _settings;
  FuelStore? _fuelStore;
  LinkReceiver? _receiver;
  bool storesReady = false;

  SettingsStore get settings => _settings!;
  FuelStore get fuelStore => _fuelStore!;
  LinkReceiver get receiver => _receiver!;
  String get manualCity => _settings?.manualCity ?? '台北';
  String get vehicleName => _settings?.vehicleName ?? 'MAZDA3';
  String get updateManifestUrl => _settings?.updateManifestUrl ?? '';

  CockpitPage page = CockpitPage.instruments;
  WeatherSnapshot? weather;
  String weatherStatus = '尚未取得天氣';
  bool weatherLoading = false;
  GpsFix? gps;
  String gpsStatus = '尚未取得定位';
  Attitude? attitude;
  double? magneticHeading;
  bool bluetoothAvailable = false;
  bool bluetoothEnabled = false;
  String bluetoothMessage = '正在讀取藍牙狀態';
  List<BluetoothDeviceInfo> bonded = [];
  List<BluetoothDeviceInfo> nearby = [];
  bool scanning = false;
  List<LaunchableApp> installedApps = [];
  List<String> dockPackages = const ['com.brave.browser'];
  bool braveInstalled = false;
  bool preferBrave = true;
  String pin = '000000';
  List<String> receiverUrls = [];
  String? receiverError;
  String? pendingLink;
  String? activeLink;
  String? banner;
  bool parkedConfirmed = false;
  bool externalVideoActive = false;
  bool inAppPlayerVisible = false;
  bool braveHiddenForDrive = false;
  bool nightMode = false;
  SpeedDisplayMode speedDisplayMode = SpeedDisplayMode.digital;
  int speedLimitKmh = 0;
  bool speedWarningSound = true;
  HomePanel homePanel = HomePanel.weather;
  SidebarSide sidebarSide = SidebarSide.left;
  ThemePreference themePreference = ThemePreference.auto;
  ParkingSpot? parkingSpot;
  final TripComputer trip = TripComputer();
  bool bluetoothAudioConnected = false;
  bool _pictureHiddenAnnounced = false;
  bool _speedAlertActive = false;
  DateTime? _lastSpeedToneAt;
  List<FuelFill> fuelFills = [];
  NowPlaying nowPlaying = NowPlaying.unavailable('正在讀取播放狀態');
  NavGuidance navGuidance = NavGuidance.idle(permissionGranted: false);
  int? androidSdk;
  int versionCode = 0;
  String versionName = '';
  String updateStatus = '尚未檢查更新';
  bool updateBusy = false;
  DateTime now = DateTime.now();

  Timer? _clock;
  Timer? _bannerTimer;
  Timer? _weatherTimer;
  StreamSubscription<GpsFix>? _gpsSub;
  StreamSubscription<void>? _sensorSub;
  StreamSubscription<Map<String, dynamic>>? _btSub;
  StreamSubscription<ReceivedLinkEvent>? _linkSub;
  bool _ready = false;

  DriveSafety get safety => DriveSafety(
        speedKmh: gps?.speedKmh,
        gpsAvailable: gps != null,
        parkedConfirmed: parkedConfirmed,
      );

  bool get hideVideoPicture => !safety.pictureAllowed;

  SpeedAlertLevel get speedAlert => speedAlertLevel(
        speedKmh: gps?.speedKmh,
        limitKmh: storesReady ? speedLimitKmh : 0,
      );

  bool get speedFlashOn =>
      speedAlert != SpeedAlertLevel.none && now.second.isEven;

  double? get headingDeg {
    final gpsHeading = gps?.headingDeg;
    final speed = gps?.speedKmh ?? 0;
    if (gpsHeading != null && speed >= 3) {
      return gpsHeading;
    }
    return magneticHeading;
  }

  FuelSummary get fuelSummary => summarizeFuel(fuelFills);

  bool get useLightTheme => resolveLightTheme(themePreference, now);

  Future<void> start() async {
    if (_ready) {
      return;
    }
    _ready = true;
    final prefs = await SharedPreferences.getInstance();
    _settings = SettingsStore(prefs);
    _fuelStore = FuelStore(prefs);
    storesReady = true;
    pin = settings.pin();
    preferBrave = settings.preferBrave;
    dockPackages = settings.shortcuts();
    speedDisplayMode = settings.speedDisplayMode;
    speedLimitKmh = settings.speedLimitKmh;
    speedWarningSound = settings.speedWarningSound;
    nightMode = settings.nightMode;
    homePanel = settings.homePanel;
    sidebarSide = settings.sidebarSide;
    themePreference = settings.themePreference;
    parkingSpot = settings.parkingSpot();
    final version = await native.appVersionInfo();
    versionCode = (version['versionCode'] as num?)?.toInt() ?? 0;
    versionName = version['versionName'] as String? ?? '';
    fuelFills = fuelStore.load();
    if (screenshotDemo && fuelFills.isEmpty) {
      fuelFills = sampleScreenshotFills();
    }
    if (screenshotDemo) {
      navGuidance = sampleScreenshotGuidance();
    }
    _receiver = LinkReceiver(pinProvider: () => pin);
    await receiver.start();
    receiverError = receiver.lastError;
    receiverUrls = await receiver.localUrls();
    _linkSub = receiver.events.listen(_onReceivedLink);

    androidSdk = await native.androidSdkInt();
    await _requestRuntimePermissions();
    // Weather only needs the manual city fallback, so start it before the
    // slower Bluetooth and installed-app scans.
    unawaited(refreshWeather());
    _weatherTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      refreshWeather();
    });

    await refreshBluetooth();
    await refreshApps();
    _btSub = native.bluetoothEvents().listen(_onBluetoothEvent);

    _gpsSub = location.fixes.listen(_onFix);
    await location.start();
    gpsStatus = location.statusMessage;

    _sensorSub = sensors.changes.listen((_) {
      attitude = sensors.attitude;
      magneticHeading = sensors.magneticHeadingDeg;
      notifyListeners();
    });
    await sensors.start();

    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      now = DateTime.now();
      gpsStatus = location.statusMessage;
      refreshMedia();
      notifyListeners();
    });
    await refreshMedia();
    notifyListeners();
    unawaited(checkForUpdate());
  }

  Future<void> _requestRuntimePermissions() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    await Permission.locationWhenInUse.request();
    final sdk = androidSdk ?? 0;
    if (sdk >= 31) {
      await Permission.bluetoothConnect.request();
      await Permission.bluetoothScan.request();
    }
  }

  Future<void> refreshWeather() async {
    weatherLoading = true;
    weatherStatus = '正在更新天氣';
    notifyListeners();
    try {
      final fix = gps;
      if (fix != null) {
        weather = await weatherService.fetch(
          latitude: fix.latitude,
          longitude: fix.longitude,
          placeName: '目前位置',
          fromGps: true,
        );
      } else {
        weather = await weatherService.fetch(
          latitude: settings.manualLat,
          longitude: settings.manualLon,
          placeName: settings.manualCity,
          fromGps: false,
        );
      }
      weatherStatus = weather!.fromGps ? '依目前定位更新' : '使用手動城市：${weather!.placeName}';
    } catch (error) {
      weatherStatus = error.toString();
    } finally {
      weatherLoading = false;
      notifyListeners();
    }
  }

  Future<void> setManualCity(String query) async {
    final places = await weatherService.searchCity(query);
    if (places.isEmpty) {
      weatherStatus = '找不到這個城市';
      notifyListeners();
      return;
    }
    final place = places.first;
    await settings.setManualPlace(
      city: place.label,
      latitude: place.latitude,
      longitude: place.longitude,
    );
    await refreshWeather();
  }

  Future<void> refreshBluetooth() async {
    final status = await native.bluetoothStatus();
    bluetoothAvailable = status['available'] == true;
    bluetoothEnabled = status['enabled'] == true;
    bluetoothMessage = (status['message'] as String?) ??
        (bluetoothEnabled ? '藍牙已開啟' : '藍牙未開啟或此車機沒有藍牙');
    bonded = await native.bondedDevices();
    final connectedNow = bonded.any((device) => device.connected);
    final disconnected = bluetoothAudioConnected && !connectedNow;
    bluetoothAudioConnected = connectedNow;
    if (disconnected) {
      _maybeRecordParking(automatic: true);
    }
    notifyListeners();
  }

  Future<void> startScan() async {
    nearby = [];
    scanning = true;
    notifyListeners();
    try {
      await native.startDiscovery();
    } catch (error) {
      scanning = false;
      bluetoothMessage = '無法開始搜尋附近裝置，請確認定位與藍牙權限';
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    await native.stopDiscovery();
    scanning = false;
    notifyListeners();
  }

  Future<void> pair(String address) async {
    bluetoothMessage = '正在配對…';
    notifyListeners();
    final ok = await native.pairDevice(address);
    bluetoothMessage = ok ? '已送出配對要求' : '配對失敗，請改用系統藍牙設定';
    await refreshBluetooth();
  }

  Future<void> connect(String address) async {
    bluetoothMessage = await native.connectDevice(address);
    notifyListeners();
    await refreshBluetooth();
  }

  Future<void> refreshApps() async {
    installedApps = await native.launchableApps();
    braveInstalled = await native.isPackageInstalled('com.brave.browser');
    notifyListeners();
  }

  Future<void> launchApp(String packageName) async {
    if (packageName == 'com.brave.browser' && !braveInstalled) {
      _setBanner('尚未安裝 Brave 瀏覽器');
      notifyListeners();
      return;
    }
    final ok = await native.launchPackage(packageName);
    if (!ok) {
      _setBanner('無法開啟這個應用程式');
      notifyListeners();
    }
  }

  Future<void> setDockPackages(List<String> packages) async {
    await settings.setShortcuts(packages);
    dockPackages = settings.shortcuts();
    notifyListeners();
  }

  Future<void> regeneratePin() async {
    pin = settings.regeneratePin();
    notifyListeners();
  }

  Future<void> setPreferBrave(bool value) async {
    preferBrave = value;
    await settings.setPreferBrave(value);
    notifyListeners();
  }

  void confirmParked() {
    parkedConfirmed = true;
    _setBanner(null);
    unawaited(_syncVideoPicture());
    notifyListeners();
  }

  void setPage(CockpitPage next) {
    page = next;
    notifyListeners();
  }

  Future<String?> submitLink(String raw, {VideoOpenMode? mode}) async {
    late final ParsedLink parsed;
    try {
      parsed = parseVideoLink(raw);
    } on LinkParseException catch (error) {
      return error.message;
    }

    pendingLink = parsed.uri.toString();
    if (safety.isMoving) {
      // Brave would show the picture. Keep playback inside the app and hide it.
      return openLink(parsed.uri.toString(), VideoOpenMode.inApp);
    }
    if (!safety.videoAllowed) {
      _setBanner(safety.blockReason);
      page = CockpitPage.video;
      notifyListeners();
      return safety.blockReason;
    }

    final chosen = mode ?? (preferBrave ? VideoOpenMode.brave : VideoOpenMode.inApp);
    return openLink(parsed.uri.toString(), chosen);
  }

  Future<String?> openLink(String url, VideoOpenMode mode) async {
    if (safety.isMoving && mode == VideoOpenMode.brave) {
      mode = VideoOpenMode.inApp;
    }
    if (!safety.videoAllowed && !safety.isMoving) {
      pendingLink = url;
      _setBanner(safety.blockReason);
      page = CockpitPage.video;
      notifyListeners();
      return safety.blockReason;
    }

    pendingLink = url;
    activeLink = url;
    _setBanner(null);

    if (mode == VideoOpenMode.brave) {
      if (!braveInstalled) {
        _setBanner('尚未安裝 Brave，改用內建播放器');
        inAppPlayerVisible = true;
        page = CockpitPage.video;
        notifyListeners();
        return banner;
      }
      final opened = await native.openUrlInPackage(url, 'com.brave.browser');
      if (!opened) {
        _setBanner('無法開啟 Brave，改用內建播放器');
        inAppPlayerVisible = true;
        page = CockpitPage.video;
        notifyListeners();
        return banner;
      }
      externalVideoActive = true;
      braveHiddenForDrive = false;
      inAppPlayerVisible = false;
      page = CockpitPage.video;
      notifyListeners();
      return null;
    }

    inAppPlayerVisible = true;
    externalVideoActive = false;
    page = CockpitPage.video;
    notifyListeners();
    return null;
  }

  void hideInAppPlayer() {
    inAppPlayerVisible = false;
    notifyListeners();
  }

  Future<void> saveFuel(FuelFill fill) async {
    validateFuelFill(
      odometerKm: fill.odometerKm,
      liters: fill.liters,
      totalCostTwd: fill.totalCostTwd,
      existing: fuelFills,
      editingId: fill.id,
    );
    final index = fuelFills.indexWhere((item) => item.id == fill.id);
    if (index >= 0) {
      fuelFills[index] = fill;
    } else {
      fuelFills.add(fill);
    }
    fuelFills.sort((a, b) => b.odometerKm.compareTo(a.odometerKm));
    if (!screenshotDemo) {
      await fuelStore.save(fuelFills);
    }
    notifyListeners();
  }

  Future<void> deleteFuel(String id) async {
    fuelFills.removeWhere((item) => item.id == id);
    if (!screenshotDemo) {
      await fuelStore.save(fuelFills);
    }
    notifyListeners();
  }

  Future<void> refreshMedia() async {
    nowPlaying = await native.mediaStatus();
    if (!screenshotDemo) {
      navGuidance = await native.navGuidance();
    }
  }

  Future<void> mediaPlayPause() async {
    await native.mediaControl('playPause');
    await refreshMedia();
    notifyListeners();
  }

  Future<void> mediaNext() async {
    await native.mediaControl('next');
    await refreshMedia();
    notifyListeners();
  }

  Future<void> mediaPrevious() async {
    await native.mediaControl('previous');
    await refreshMedia();
    notifyListeners();
  }

  Future<void> openNavigation() async {
    final fix = gps;
    final opened = await native.openNavigation(
      latitude: fix?.latitude ?? (storesReady ? settings.manualLat : null),
      longitude: fix?.longitude ?? (storesReady ? settings.manualLon : null),
    );
    if (!opened) {
      _setBanner('無法開啟導航，請確認已安裝地圖應用');
      notifyListeners();
    }
  }

  Future<void> setVehicleName(String value) async {
    await settings.setVehicleName(value);
    notifyListeners();
  }

  Future<void> setUpdateManifestUrl(String value) async {
    await settings.setUpdateManifestUrl(value);
    notifyListeners();
  }

  Future<void> checkForUpdate({bool userInitiated = false}) async {
    if (!storesReady) {
      return;
    }
    if (updateBusy) {
      return;
    }
    updateBusy = true;
    updateStatus = '正在檢查更新';
    notifyListeners();
    try {
      final manifest = await updateService.fetchLatest(
        overrideUrl: settings.updateManifestUrl,
      );
      if (manifest.versionCode <= versionCode) {
        updateStatus = '已是最新版本 $versionName';
        if (userInitiated) {
          _setBanner(updateStatus);
        }
        return;
      }
      updateStatus = '發現新版本 ${manifest.versionName}';
      if (!native.isAndroid || versionCode <= 0) {
        _setBanner('發現新版本 ${manifest.versionName}，請在 Android 車機上更新');
        return;
      }
      if (safety.isMoving) {
        _setBanner('發現新版本 ${manifest.versionName}，請停車後再更新');
        return;
      }
      _setBanner('發現新版本 ${manifest.versionName}，正在下載');
      notifyListeners();
      final bytes = await updateService.downloadApk(manifest.apkUrl);
      final dir = await getTemporaryDirectory();
      final updates = Directory('${dir.path}/updates');
      await updates.create(recursive: true);
      final file = File('${updates.path}/mazda3-cockpit.apk');
      await file.writeAsBytes(bytes, flush: true);
      final result = await native.verifyAndInstallApk(file.path);
      final ok = result['ok'] == true;
      updateStatus = result['message'] as String? ?? (ok ? '請確認安裝' : '更新失敗');
      _setBanner(updateStatus);
    } catch (error) {
      updateStatus = error.toString();
      if (userInitiated) {
        _setBanner(updateStatus);
      }
    } finally {
      updateBusy = false;
      notifyListeners();
    }
  }

  void clearBanner() {
    _bannerTimer?.cancel();
    _setBanner(null);
    notifyListeners();
  }

  void _setBanner(String? message) {
    _bannerTimer?.cancel();
    banner = message;
    if (message == null) {
      return;
    }
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (banner == message) {
        banner = null;
        notifyListeners();
      }
    });
  }

  Future<void> setSidebarSide(SidebarSide side) async {
    sidebarSide = side;
    if (storesReady) {
      await settings.setSidebarSide(side);
    }
    notifyListeners();
  }

  Future<void> setThemePreference(ThemePreference preference) async {
    themePreference = preference;
    if (storesReady) {
      await settings.setThemePreference(preference);
    }
    notifyListeners();
  }

  void _onFix(GpsFix fix) {
    final firstFix = gps == null;
    gps = fix;
    gpsStatus = location.statusMessage;
    trip.add(fix);
    if (firstFix) {
      unawaited(refreshWeather());
    }
    _handleSpeedWarning();
    if (safety.isMoving) {
      parkedConfirmed = false;
    }
    unawaited(_syncVideoPicture());
    notifyListeners();
  }

  Future<void> _syncVideoPicture() async {
    if (safety.isMoving) {
      if ((inAppPlayerVisible || externalVideoActive) && !_pictureHiddenAnnounced) {
        _setBanner('行駛中已隱藏影片畫面，聲音繼續播放');
        _pictureHiddenAnnounced = true;
      }
      if (externalVideoActive && !braveHiddenForDrive) {
        // Hide Brave's picture. Do not pause it or send a stop command.
        await native.bringToFront();
        braveHiddenForDrive = true;
        // If Brave paused itself after leaving the foreground, ask the
        // current media session to continue. This cannot force Brave to
        // keep decoding if the browser suspends background playback.
        await native.mediaControl('play');
      }
      return;
    }
    _pictureHiddenAnnounced = false;
    if (braveHiddenForDrive && safety.pictureAllowed) {
      braveHiddenForDrive = false;
      externalVideoActive = true;
      await native.launchPackage('com.brave.browser');
    }
  }

  void _handleSpeedWarning() {
    final alert = speedAlert;
    if (alert == SpeedAlertLevel.none) {
      _speedAlertActive = false;
      return;
    }
    if (!speedWarningSound) {
      _speedAlertActive = true;
      return;
    }
    final last = _lastSpeedToneAt;
    final due = last == null || now.difference(last) >= const Duration(seconds: 4);
    if (!_speedAlertActive || due) {
      _lastSpeedToneAt = now;
      unawaited(native.playWarningTone());
    }
    _speedAlertActive = true;
  }

  Future<void> rememberParking({bool automatic = false}) async {
    final fix = gps;
    if (fix == null) {
      if (!automatic) {
        _setBanner('尚無 GPS，無法記住車位');
        notifyListeners();
      }
      return;
    }
    final spot = ParkingSpot(
      latitude: fix.latitude,
      longitude: fix.longitude,
      recordedAt: DateTime.now(),
      automatic: automatic,
    );
    parkingSpot = spot;
    if (storesReady) {
      await settings.setParkingSpot(spot);
    }
    _setBanner(automatic ? '已自動記住停車位置' : '已記住車位');
    notifyListeners();
  }

  void _maybeRecordParking({required bool automatic}) {
    final speed = gps?.speedKmh;
    if (gps == null || speed == null || speed > 1.5) {
      return;
    }
    unawaited(rememberParking(automatic: automatic));
  }

  Future<void> openParkingNavigation() async {
    final spot = parkingSpot;
    if (spot == null) {
      _setBanner('尚未記住車位');
      notifyListeners();
      return;
    }
    final opened = await native.openNavigation(
      latitude: spot.latitude,
      longitude: spot.longitude,
    );
    if (!opened) {
      _setBanner('無法開啟導航，請確認已安裝地圖應用');
      notifyListeners();
    }
  }

  Future<void> resetTrip() async {
    final speed = gps?.speedKmh ?? 0;
    if (speed >= movingSpeedKmh) {
      _setBanner('請停車後再重設行程');
      notifyListeners();
      return;
    }
    trip.reset();
    _setBanner('行程已重設');
    notifyListeners();
  }

  Future<void> cycleHomePanel() async {
    const order = HomePanel.values;
    final next = order[(homePanel.index + 1) % order.length];
    homePanel = next;
    if (storesReady) {
      await settings.setHomePanel(next);
    }
    notifyListeners();
  }

  Future<void> setNightMode(bool value) async {
    nightMode = value;
    if (storesReady) {
      await settings.setNightMode(value);
    }
    notifyListeners();
  }

  Future<void> setSpeedDisplayMode(SpeedDisplayMode mode) async {
    speedDisplayMode = mode;
    if (storesReady) {
      await settings.setSpeedDisplayMode(mode);
    }
    notifyListeners();
  }

  Future<void> setSpeedLimitKmh(int value) async {
    speedLimitKmh = value;
    if (storesReady) {
      await settings.setSpeedLimitKmh(value);
    }
    notifyListeners();
  }

  Future<void> setSpeedWarningSound(bool value) async {
    speedWarningSound = value;
    if (storesReady) {
      await settings.setSpeedWarningSound(value);
    }
    notifyListeners();
  }

  void _onBluetoothEvent(Map<String, dynamic> event) {
    final type = event['type'] as String? ?? '';
    if (type == 'found') {
      final device = BluetoothDeviceInfo(
        name: (event['name'] as String?)?.trim().isNotEmpty == true
            ? event['name'] as String
            : '未命名裝置',
        address: event['address'] as String? ?? '',
        bonded: event['bonded'] == true,
        connected: false,
      );
      if (device.address.isEmpty) {
        return;
      }
      nearby.removeWhere((item) => item.address == device.address);
      nearby.add(device);
      notifyListeners();
    } else if (type == 'discoveryFinished') {
      scanning = false;
      notifyListeners();
    } else if (type == 'state') {
      refreshBluetooth();
    }
  }

  Future<void> _onReceivedLink(ReceivedLinkEvent event) async {
    pendingLink = event.url;
    _setBanner('收到手機傳來的連結');
    page = CockpitPage.video;
    notifyListeners();
    if (safety.videoAllowed || safety.isMoving) {
      await submitLink(event.url);
    } else {
      _setBanner(safety.blockReason);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _bannerTimer?.cancel();
    _weatherTimer?.cancel();
    _gpsSub?.cancel();
    _sensorSub?.cancel();
    _btSub?.cancel();
    _linkSub?.cancel();
    location.dispose();
    sensors.dispose();
    _receiver?.dispose();
    super.dispose();
  }
}
