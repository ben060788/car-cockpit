import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/models.dart';

/// GPS altitude in meters, or null when the platform did not report one.
///
/// Geolocator fills a missing altitude with `0.0`. That placeholder is not a
/// sea-level reading, so callers must use [Position.hasAltitude].
double? reportedAltitudeMeters(Position position) {
  if (!position.hasAltitude || !position.altitude.isFinite) {
    return null;
  }
  return position.altitude;
}

class LocationService {
  StreamSubscription<Position>? _subscription;
  final _controller = StreamController<GpsFix>.broadcast();

  Stream<GpsFix> get fixes => _controller.stream;

  String statusMessage = '尚未取得定位';
  bool permissionGranted = false;
  bool serviceEnabled = false;
  GpsFix? lastFix;
  bool _usingLocationManager = false;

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
    await _emitLastKnown(forceLocationManager: false);
    final fusedStarted = await _listen(forceLocationManager: false);
    if (!fusedStarted) {
      await _listen(forceLocationManager: true);
    }
    unawaited(_primeCurrentPosition());
  }

  Future<void> _primeCurrentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _settings(forceLocationManager: _usingLocationManager),
      ).timeout(const Duration(seconds: 8));
      _emit(position);
    } catch (_) {
      if (!_usingLocationManager && lastFix == null) {
        try {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: _settings(forceLocationManager: true),
          ).timeout(const Duration(seconds: 8));
          _emit(position);
          await _listen(forceLocationManager: true);
        } catch (_) {
          if (lastFix == null) {
            statusMessage = '正在搜尋 GPS，室內或剛啟動時可能較慢';
          }
        }
      } else if (lastFix == null) {
        statusMessage = '正在搜尋 GPS，室內或剛啟動時可能較慢';
      }
    }
  }

  Future<void> _emitLastKnown({required bool forceLocationManager}) async {
    try {
      final position = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: forceLocationManager,
      );
      if (position != null) {
        _emit(position);
      }
    } catch (_) {
      // A missing cached fix is normal on a fresh install.
    }
  }

  Future<bool> _listen({required bool forceLocationManager}) async {
    try {
      await _subscription?.cancel();
      _usingLocationManager = forceLocationManager;
      _subscription = Geolocator.getPositionStream(
        locationSettings: _settings(forceLocationManager: forceLocationManager),
      ).listen(
        _emit,
        onError: (Object error) {
          if (!forceLocationManager) {
            unawaited(_listen(forceLocationManager: true));
            return;
          }
          statusMessage = 'GPS 讀取失敗';
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  LocationSettings _settings({required bool forceLocationManager}) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 1),
        forceLocationManager: forceLocationManager,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    );
  }

  void _emit(Position position) {
    final fix = GpsFix(
      latitude: position.latitude,
      longitude: position.longitude,
      timestamp: position.timestamp,
      speedMps: position.speed >= 0 ? position.speed : null,
      headingDeg: position.heading >= 0 ? position.heading : null,
      altitudeM: reportedAltitudeMeters(position),
      accuracyM: position.accuracy >= 0 ? position.accuracy : null,
    );
    lastFix = fix;
    statusMessage = 'GPS 已定位';
    if (!_controller.isClosed) {
      _controller.add(fix);
    }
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
