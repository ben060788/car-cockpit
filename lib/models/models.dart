class WeatherSnapshot {
  const WeatherSnapshot({
    required this.placeName,
    required this.temperatureC,
    required this.humidityPercent,
    required this.windKmh,
    required this.weatherCode,
    required this.rainProbabilityPercent,
    required this.observedAt,
    required this.daily,
    required this.fromGps,
  });

  final String placeName;
  final double temperatureC;
  final int humidityPercent;
  final double windKmh;
  final int weatherCode;
  final int? rainProbabilityPercent;
  final DateTime observedAt;
  final List<DailyForecast> daily;
  final bool fromGps;
}

class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.minC,
    required this.maxC,
    required this.rainProbabilityPercent,
  });

  final DateTime date;
  final int weatherCode;
  final double minC;
  final double maxC;
  final int? rainProbabilityPercent;
}

class GpsFix {
  const GpsFix({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.speedMps,
    this.headingDeg,
    this.altitudeM,
    this.accuracyM,
  });

  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double? speedMps;
  final double? headingDeg;
  final double? altitudeM;
  final double? accuracyM;

  double? get speedKmh {
    final speed = speedMps;
    if (speed == null || speed.isNaN || speed < 0) {
      return null;
    }
    return speed * 3.6;
  }
}

class Attitude {
  const Attitude({required this.pitchDeg, required this.rollDeg});

  final double pitchDeg;
  final double rollDeg;
}

class BluetoothDeviceInfo {
  const BluetoothDeviceInfo({
    required this.name,
    required this.address,
    required this.bonded,
    required this.connected,
  });

  final String name;
  final String address;
  final bool bonded;
  final bool connected;
}

class LaunchableApp {
  const LaunchableApp({
    required this.packageName,
    required this.label,
    this.iconPng,
  });

  final String packageName;
  final String label;
  final List<int>? iconPng;
}

class ParkingSpot {
  const ParkingSpot({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.automatic,
  });

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final bool automatic;

  Map<String, Object?> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'recordedAt': recordedAt.toIso8601String(),
        'automatic': automatic,
      };

  factory ParkingSpot.fromJson(Map<String, dynamic> json) {
    return ParkingSpot(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      automatic: json['automatic'] == true,
    );
  }
}

enum SpeedDisplayMode { digital, tape }

enum HomePanel { weather, compass, attitude, trip, parking }

enum SidebarSide { left, right }

class FuelFill {
  const FuelFill({
    required this.id,
    required this.date,
    required this.odometerKm,
    required this.liters,
    required this.totalCostTwd,
    required this.fullTank,
    this.note,
  });

  final String id;
  final DateTime date;
  final double odometerKm;
  final double liters;
  final double totalCostTwd;
  final bool fullTank;
  final String? note;

  double get pricePerLiter => liters <= 0 ? 0 : totalCostTwd / liters;

  Map<String, Object?> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'odometerKm': odometerKm,
        'liters': liters,
        'totalCostTwd': totalCostTwd,
        'fullTank': fullTank,
        'note': note,
      };

  factory FuelFill.fromJson(Map<String, dynamic> json) {
    return FuelFill(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      odometerKm: (json['odometerKm'] as num).toDouble(),
      liters: (json['liters'] as num).toDouble(),
      totalCostTwd: (json['totalCostTwd'] as num).toDouble(),
      fullTank: json['fullTank'] as bool,
      note: json['note'] as String?,
    );
  }

  FuelFill copyWith({
    DateTime? date,
    double? odometerKm,
    double? liters,
    double? totalCostTwd,
    bool? fullTank,
    String? note,
  }) {
    return FuelFill(
      id: id,
      date: date ?? this.date,
      odometerKm: odometerKm ?? this.odometerKm,
      liters: liters ?? this.liters,
      totalCostTwd: totalCostTwd ?? this.totalCostTwd,
      fullTank: fullTank ?? this.fullTank,
      note: note ?? this.note,
    );
  }
}

class FuelInterval {
  const FuelInterval({
    required this.start,
    required this.end,
    required this.distanceKm,
    required this.liters,
    required this.costTwd,
  });

  final FuelFill start;
  final FuelFill end;
  final double distanceKm;
  final double liters;
  final double costTwd;

  double get kmPerLiter => liters <= 0 ? 0 : distanceKm / liters;
  double get litersPer100Km => distanceKm <= 0 ? 0 : liters / distanceKm * 100;
}

class FuelSummary {
  const FuelSummary({
    required this.intervals,
    required this.averageKmPerLiter,
    required this.averageLitersPer100Km,
    required this.totalCostTwd,
    required this.totalLiters,
    required this.costPerKm,
    required this.pendingPartialLiters,
    required this.hasOpenInterval,
  });

  final List<FuelInterval> intervals;
  final double? averageKmPerLiter;
  final double? averageLitersPer100Km;
  final double totalCostTwd;
  final double totalLiters;
  final double? costPerKm;
  final double pendingPartialLiters;
  final bool hasOpenInterval;
}

class NowPlaying {
  const NowPlaying({
    required this.permissionGranted,
    required this.hasSession,
    required this.isPlaying,
    required this.title,
    required this.artist,
    required this.appName,
    required this.packageName,
    required this.message,
  });

  final bool permissionGranted;
  final bool hasSession;
  final bool isPlaying;
  final String title;
  final String artist;
  final String appName;
  final String packageName;
  final String message;

  factory NowPlaying.unavailable(String message) {
    return NowPlaying(
      permissionGranted: false,
      hasSession: false,
      isPlaying: false,
      title: '',
      artist: '',
      appName: '',
      packageName: '',
      message: message,
    );
  }

  factory NowPlaying.fromMap(Map<String, dynamic> map) {
    return NowPlaying(
      permissionGranted: map['permissionGranted'] == true,
      hasSession: map['hasSession'] == true,
      isPlaying: map['isPlaying'] == true,
      title: map['title'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      packageName: map['packageName'] as String? ?? '',
      message: map['message'] as String? ?? '',
    );
  }
}

enum CockpitPage { instruments, navigation, music, video, fuel, bluetooth, settings }

enum VideoOpenMode { brave, inApp }
