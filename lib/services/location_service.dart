import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/models.dart';

class LocationService {
  StreamSubscription<Position>? _subscription;
  final _controller = StreamController<GpsFix>.broadcast();

  Stream<GpsFix> get fixes => _controller.stream;

  String statusMessage = '尚未取得定位';
  bool permissionGranted = false;
  bool serviceEnabled = false;
  GpsFix? lastFix;

  Future<void> start() async {
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      serviceEnabled = false;
      statusMessage = '此裝置沒有可用的定位服務';
      return;
    }

    if (!serviceEnabled) {
      statusMessage = '定位服務已關閉';
      return;
    }

    permissionGranted = await _ensurePermission();
    if (!permissionGranted) {
      statusMessage = '尚未授予定位權限';
      return;
    }

    statusMessage = '正在搜尋 GPS';
    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 0,
            intervalDuration: const Duration(seconds: 1),
            forceLocationManager: true,
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
          );

    await _subscription?.cancel();
    _subscription = Geolocator.getPositionStream(locationSettings: settings).listen(
      (position) {
        final fix = GpsFix(
          latitude: position.latitude,
          longitude: position.longitude,
          timestamp: position.timestamp,
          speedMps: position.speed >= 0 ? position.speed : null,
          headingDeg: position.heading >= 0 ? position.heading : null,
          altitudeM: position.altitude.isFinite ? position.altitude : null,
          accuracyM: position.accuracy >= 0 ? position.accuracy : null,
        );
        lastFix = fix;
        statusMessage = 'GPS 已定位';
        _controller.add(fix);
      },
      onError: (Object error) {
        statusMessage = 'GPS 讀取失敗';
      },
    );
  }

  Future<bool> _ensurePermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final status = await Permission.locationWhenInUse.request();
      if (status.isGranted) {
        return true;
      }
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
