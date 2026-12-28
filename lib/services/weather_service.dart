import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class WeatherException implements Exception {
  WeatherException(this.message);
  final String message;

  @override
  String toString() => message;
}

class GeoPlace {
  const GeoPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String? admin;

  String get label {
    if (admin == null || admin!.isEmpty || admin == name) {
      return name;
    }
    return '$name，$admin';
  }
}

class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<WeatherSnapshot> fetch({
    required double latitude,
    required double longitude,
    required String placeName,
    required bool fromGps,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toStringAsFixed(4),
      'longitude': longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,precipitation',
      'hourly': 'precipitation_probability',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'Asia/Taipei',
      'forecast_days': '3',
      'wind_speed_unit': 'kmh',
    });

    final response = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw WeatherException('天氣服務暫時無法使用（${response.statusCode}）');
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw WeatherException('天氣資料格式不正確');
    }
    final current = json['current'];
    if (current is! Map<String, dynamic>) {
      throw WeatherException('目前沒有天氣觀測資料');
    }

    final temperature = _asDouble(current['temperature_2m']);
    final humidity = _asInt(current['relative_humidity_2m']);
    final wind = _asDouble(current['wind_speed_10m']);
    final code = _asInt(current['weather_code']);
    if (temperature == null || humidity == null || wind == null || code == null) {
      throw WeatherException('天氣資料不完整');
    }

    final rain = _rainProbabilityNow(json);
    final daily = _parseDaily(json);
    final observedRaw = current['time'] as String?;
    final observedAt =
        observedRaw == null ? DateTime.now() : DateTime.tryParse(observedRaw) ?? DateTime.now();

    return WeatherSnapshot(
      placeName: placeName,
      temperatureC: temperature,
      humidityPercent: humidity,
      windKmh: wind,
      weatherCode: code,
      rainProbabilityPercent: rain,
      observedAt: observedAt,
      daily: daily,
      fromGps: fromGps,
    );
  }

  Future<List<GeoPlace>> searchCity(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmed,
      'count': '6',
      'language': 'zh',
      'format': 'json',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw WeatherException('城市搜尋失敗');
    }
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      return const [];
    }
    final results = json['results'];
    if (results is! List) {
      return const [];
    }
    return results.whereType<Map<String, dynamic>>().map((item) {
      return GeoPlace(
        name: item['name'] as String? ?? trimmed,
        latitude: (item['latitude'] as num).toDouble(),
        longitude: (item['longitude'] as num).toDouble(),
        admin: item['admin1'] as String?,
      );
    }).toList();
  }

  int? _rainProbabilityNow(Map<String, dynamic> json) {
    final hourly = json['hourly'];
    if (hourly is! Map<String, dynamic>) {
      return null;
    }
    final times = hourly['time'];
    final probs = hourly['precipitation_probability'];
    if (times is! List || probs is! List || times.isEmpty) {
      return null;
    }
    final now = DateTime.now();
    var bestIndex = 0;
    var bestDelta = 1 << 30;
    for (var i = 0; i < times.length; i++) {
      final parsed = DateTime.tryParse(times[i].toString());
      if (parsed == null) {
        continue;
      }
      final delta = parsed.difference(now).inMinutes.abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        bestIndex = i;
      }
    }
    if (bestIndex >= probs.length) {
      return null;
    }
    return _asInt(probs[bestIndex]);
  }

  List<DailyForecast> _parseDaily(Map<String, dynamic> json) {
    final daily = json['daily'];
    if (daily is! Map<String, dynamic>) {
      return const [];
    }
    final times = daily['time'];
    final codes = daily['weather_code'];
    final mins = daily['temperature_2m_min'];
    final maxs = daily['temperature_2m_max'];
    final rains = daily['precipitation_probability_max'];
    if (times is! List || codes is! List || mins is! List || maxs is! List) {
      return const [];
    }
    final items = <DailyForecast>[];
    for (var i = 0; i < times.length; i++) {
      final date = DateTime.tryParse(times[i].toString());
      final code = i < codes.length ? _asInt(codes[i]) : null;
      final minC = i < mins.length ? _asDouble(mins[i]) : null;
      final maxC = i < maxs.length ? _asDouble(maxs[i]) : null;
      if (date == null || code == null || minC == null || maxC == null) {
        continue;
      }
      items.add(
        DailyForecast(
          date: date,
          weatherCode: code,
          minC: minC,
          maxC: maxC,
          rainProbabilityPercent:
              rains is List && i < rains.length ? _asInt(rains[i]) : null,
        ),
      );
    }
    return items;
  }

  double? _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }

  int? _asInt(Object? value) {
    if (value is num) {
      return value.round();
    }
    return null;
  }
}
