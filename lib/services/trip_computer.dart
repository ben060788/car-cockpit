import 'dart:math' as math;

import '../models/models.dart';

class TripComputer {
  DateTime? startedAt;
  DateTime? lastFixAt;
  double distanceMeters = 0;
  double maxSpeedKmh = 0;
  GpsFix? _lastFix;

  bool get hasTrip => startedAt != null;

  void add(GpsFix fix) {
    startedAt ??= fix.timestamp;
    final previous = _lastFix;
    _lastFix = fix;
    lastFixAt = fix.timestamp;
    final speed = fix.speedKmh;
    if (speed != null && speed > maxSpeedKmh) {
      maxSpeedKmh = speed;
    }
    if (previous == null) {
      return;
    }
    final seconds = fix.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (seconds <= 0 || seconds > 15) {
      return;
    }
    final meters = haversineMeters(
      previous.latitude,
      previous.longitude,
      fix.latitude,
      fix.longitude,
    );
    // Drop GPS jumps that imply more than about 220 km/h.
    if (meters / seconds > 60) {
      return;
    }
    distanceMeters += meters;
  }

  void reset() {
    startedAt = null;
    lastFixAt = null;
    distanceMeters = 0;
    maxSpeedKmh = 0;
    _lastFix = null;
  }

  Duration durationAt(DateTime now) {
    final start = startedAt;
    if (start == null) {
      return Duration.zero;
    }
    final end = lastFixAt ?? now;
    final elapsed = end.difference(start);
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  double? averageSpeedKmh(DateTime now) {
    final seconds = durationAt(now).inMilliseconds / 1000;
    if (seconds < 1 || distanceMeters <= 0) {
      return null;
    }
    return (distanceMeters / seconds) * 3.6;
  }
}

double haversineMeters(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  const earthRadius = 6371000.0;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
}

double _rad(double degrees) => degrees * math.pi / 180;

String formatTripDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$minutes:$seconds';
  }
  return '$minutes:$seconds';
}
