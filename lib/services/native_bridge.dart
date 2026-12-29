import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../nav/nav_guidance.dart';

class NativeBridge {
  NativeBridge();

  static const _methods = MethodChannel('tw.benxiao.mazda3_cockpit/native');
  static const _events = EventChannel('tw.benxiao.mazda3_cockpit/bluetooth');

  bool get isAndroid => defaultTargetPlatform == TargetPlatform.android;

  Future<int?> androidSdkInt() async {
    if (!isAndroid) {
      return null;
    }
    try {
      return await _methods.invokeMethod<int>('androidSdkInt');
    } on MissingPluginException {
      return null;
    }
  }

  Future<Map<String, dynamic>> bluetoothStatus() async {
    if (!isAndroid) {
      return {
        'available': false,
        'enabled': false,
        'message': '此平台沒有車機藍牙介面',
      };
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>('bluetoothStatus');
      return Map<String, dynamic>.from(result ?? const {});
    } on MissingPluginException {
      return {
        'available': false,
        'enabled': false,
        'message': '藍牙模組無法使用',
      };
    } on PlatformException catch (error) {
      return {
        'available': false,
        'enabled': false,
        'message': error.message ?? '藍牙狀態讀取失敗',
      };
    }
  }

  Future<List<BluetoothDeviceInfo>> bondedDevices() async {
    return _deviceList('bondedDevices');
  }

  Future<void> startDiscovery() async {
    if (!isAndroid) {
      return;
    }
    await _methods.invokeMethod<void>('startDiscovery');
  }

  Future<void> stopDiscovery() async {
    if (!isAndroid) {
      return;
    }
    try {
      await _methods.invokeMethod<void>('stopDiscovery');
    } on PlatformException {
      // Discovery may already be stopped.
    }
  }

  Future<bool> pairDevice(String address) async {
    if (!isAndroid) {
      return false;
    }
    final result = await _methods.invokeMethod<bool>('pairDevice', {'address': address});
    return result ?? false;
  }

  Future<String> connectDevice(String address) async {
    if (!isAndroid) {
      return '此平台無法連線藍牙裝置';
    }
    final result = await _methods.invokeMethod<String>('connectDevice', {'address': address});
    return result ?? '已送出連線要求';
  }

  Future<void> openBluetoothSettings() async {
    if (!isAndroid) {
      return;
    }
    await _methods.invokeMethod<void>('openBluetoothSettings');
  }

  Stream<Map<String, dynamic>> bluetoothEvents() {
    if (!isAndroid) {
      return const Stream.empty();
    }
    return _events.receiveBroadcastStream().map((event) {
      return Map<String, dynamic>.from(event as Map);
    });
  }

  Future<List<LaunchableApp>> launchableApps() async {
    if (!isAndroid) {
      return const [];
    }
    try {
      final result = await _methods.invokeMethod<List<dynamic>>('launchableApps');
      return (result ?? const [])
          .whereType<Map>()
          .map(
            (item) => LaunchableApp(
              packageName: item['packageName'] as String? ?? '',
              label: item['label'] as String? ?? '',
              iconPng: _iconBytes(item['iconPng']),
            ),
          )
          .where((item) => item.packageName.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const [];
    }
  }

  Future<bool> isPackageInstalled(String packageName) async {
    if (!isAndroid) {
      return false;
    }
    try {
      final result = await _methods.invokeMethod<bool>(
        'isPackageInstalled',
        {'packageName': packageName},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> launchPackage(String packageName) async {
    if (!isAndroid) {
      return false;
    }
    final result = await _methods.invokeMethod<bool>(
      'launchPackage',
      {'packageName': packageName},
    );
    return result ?? false;
  }

  Future<bool> openUrlInPackage(String url, String packageName) async {
    if (!isAndroid) {
      return false;
    }
    final result = await _methods.invokeMethod<bool>(
      'openUrlInPackage',
      {'url': url, 'packageName': packageName},
    );
    return result ?? false;
  }

  Future<bool> openNavigation({double? latitude, double? longitude}) async {
    if (!isAndroid) {
      return false;
    }
    try {
      final result = await _methods.invokeMethod<bool>('openNavigation', {
        'latitude': latitude,
        'longitude': longitude,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<NowPlaying> mediaStatus() async {
    if (!isAndroid) {
      return NowPlaying.unavailable('此平台無法讀取音樂播放狀態');
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>('mediaStatus');
      return NowPlaying.fromMap(Map<String, dynamic>.from(result ?? const {}));
    } on MissingPluginException {
      return NowPlaying.unavailable('音樂狀態模組無法使用');
    } on PlatformException catch (error) {
      return NowPlaying.unavailable(error.message ?? '無法讀取播放狀態');
    }
  }

  Future<NavGuidance> navGuidance() async {
    if (!isAndroid) {
      return NavGuidance.idle(
        permissionGranted: false,
        message: '此平台無法讀取導航通知',
      );
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>('navGuidance');
      return NavGuidance.fromMap(Map<String, dynamic>.from(result ?? const {}));
    } on MissingPluginException {
      return NavGuidance.idle(
        permissionGranted: false,
        message: '導航通知模組無法使用',
      );
    } on PlatformException catch (error) {
      return NavGuidance.idle(
        permissionGranted: false,
        message: error.message ?? '無法讀取導航通知',
      );
    }
  }

  Future<bool> mediaControl(String action) async {
    if (!isAndroid) {
      return false;
    }
    try {
      final result = await _methods.invokeMethod<bool>('mediaControl', {'action': action});
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<Map<String, dynamic>> appVersionInfo() async {
    if (!isAndroid) {
      return {'versionCode': 0, 'versionName': 'desktop'};
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>('appVersionInfo');
      return Map<String, dynamic>.from(result ?? const {});
    } on MissingPluginException {
      return {'versionCode': 0, 'versionName': ''};
    }
  }

  Future<Map<String, dynamic>> verifyAndInstallApk(String path) async {
    if (!isAndroid) {
      return {'ok': false, 'message': '只有 Android 車機可以安裝更新'};
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>(
        'verifyAndInstallApk',
        {'path': path},
      );
      return Map<String, dynamic>.from(result ?? const {});
    } on PlatformException catch (error) {
      return {'ok': false, 'message': error.message ?? '無法開啟安裝畫面'};
    }
  }

  Future<void> openNotificationAccessSettings() async {
    if (!isAndroid) {
      return;
    }
    try {
      await _methods.invokeMethod<void>('openNotificationAccessSettings');
    } on PlatformException {
      // Some head units hide this settings page.
    }
  }

  Future<void> playWarningTone() async {
    if (!isAndroid) {
      return;
    }
    try {
      await _methods.invokeMethod<void>('playWarningTone');
    } on PlatformException {
      // A missing tone generator should not interrupt driving.
    } on MissingPluginException {
      // Desktop builds have no tone generator.
    }
  }

  Future<void> bringToFront() async {
    if (!isAndroid) {
      return;
    }
    try {
      await _methods.invokeMethod<void>('bringToFront');
    } on PlatformException {
      // Best-effort on older head units.
    }
  }

  List<int>? _iconBytes(Object? raw) {
    if (raw is Uint8List) {
      return raw;
    }
    if (raw is List) {
      return raw.whereType<int>().toList();
    }
    return null;
  }

  Future<List<BluetoothDeviceInfo>> _deviceList(String method) async {
    if (!isAndroid) {
      return const [];
    }
    try {
      final result = await _methods.invokeMethod<List<dynamic>>(method);
      return (result ?? const [])
          .whereType<Map>()
          .map(
            (item) => BluetoothDeviceInfo(
              name: (item['name'] as String?)?.trim().isNotEmpty == true
                  ? item['name'] as String
                  : '未命名裝置',
              address: item['address'] as String? ?? '',
              bonded: item['bonded'] as bool? ?? false,
              connected: item['connected'] as bool? ?? false,
            ),
          )
          .where((item) => item.address.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}
