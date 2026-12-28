import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/models/models.dart';
import 'package:mazda3_cockpit/services/speed_warning.dart';
import 'package:mazda3_cockpit/services/trip_computer.dart';

GpsFix fix({
  required DateTime timestamp,
  required double lat,
  required double lon,
  double? speedMps,
}) {
  return GpsFix(
    latitude: lat,
    longitude: lon,
    timestamp: timestamp,
    speedMps: speedMps,
  );
}

void main() {
  test('trip computer accumulates distance, max speed, and average speed', () {
    final trip = TripComputer();
    final start = DateTime.utc(2026, 12, 29, 1, 0, 0);
    trip.add(fix(timestamp: start, lat: 25.0330, lon: 121.5654, speedMps: 10));
    trip.add(
      fix(
        timestamp: start.add(const Duration(seconds: 10)),
        lat: 25.0339,
        lon: 121.5654,
        speedMps: 15,
      ),
    );

    expect(trip.distanceMeters, greaterThan(90));
    expect(trip.distanceMeters, lessThan(120));
    expect(trip.maxSpeedKmh, closeTo(54, 0.1));
    expect(trip.durationAt(start.add(const Duration(seconds: 10))).inSeconds, 10);
    expect(trip.averageSpeedKmh(start.add(const Duration(seconds: 10))), greaterThan(30));
  });

  test('trip reset clears distance and speed', () {
    final trip = TripComputer();
    trip.add(
      fix(
        timestamp: DateTime.utc(2026, 12, 29),
        lat: 25,
        lon: 121,
        speedMps: 8,
      ),
    );
    trip.reset();
    expect(trip.hasTrip, isFalse);
    expect(trip.distanceMeters, 0);
    expect(trip.maxSpeedKmh, 0);
  });

  test('speed warning stays quiet at the limit and escalates above it', () {
    expect(speedAlertLevel(speedKmh: 90, limitKmh: 90), SpeedAlertLevel.none);
    expect(speedAlertLevel(speedKmh: 95, limitKmh: 90), SpeedAlertLevel.amber);
    expect(speedAlertLevel(speedKmh: 101, limitKmh: 90), SpeedAlertLevel.red);
    expect(speedAlertLevel(speedKmh: 120, limitKmh: 0), SpeedAlertLevel.none);
    expect(speedAlertLevel(speedKmh: null, limitKmh: 60), SpeedAlertLevel.none);
  });
}
