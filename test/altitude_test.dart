import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mazda3_cockpit/services/location_service.dart';

Position _position({
  required double altitude,
  required bool hasAltitude,
}) {
  return Position(
    latitude: 25.0330,
    longitude: 121.5654,
    timestamp: DateTime.utc(2026, 12, 28),
    accuracy: 5,
    altitude: altitude,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    hasAltitude: hasAltitude,
  );
}

void main() {
  test('missing GPS altitude stays unavailable instead of becoming 0 m', () {
    expect(
      reportedAltitudeMeters(_position(altitude: 0, hasAltitude: false)),
      isNull,
    );
  });

  test('reported sea-level altitude stays 0 m', () {
    expect(
      reportedAltitudeMeters(_position(altitude: 0, hasAltitude: true)),
      0,
    );
  });

  test('reported altitude keeps the GPS meter value', () {
    expect(
      reportedAltitudeMeters(_position(altitude: 18.4, hasAltitude: true)),
      18.4,
    );
  });

  test('non-finite altitude is unavailable', () {
    expect(
      reportedAltitudeMeters(_position(altitude: double.nan, hasAltitude: true)),
      isNull,
    );
  });
}
