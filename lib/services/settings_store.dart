import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../theme/day_night.dart';
import 'speed_warning.dart';

class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _pinKey = 'receiver_pin';
  static const _cityKey = 'manual_city';
  static const _latKey = 'manual_lat';
  static const _lonKey = 'manual_lon';
  static const _shortcutsKey = 'dock_shortcuts';
  static const _preferBraveKey = 'prefer_brave';
  static const _vehicleNameKey = 'vehicle_name';
  static const _updateUrlKey = 'update_manifest_url';
  static const _speedModeKey = 'speed_display_mode';
  static const _speedLimitKey = 'speed_limit_kmh';
  static const _speedSoundKey = 'speed_warning_sound';
  static const _nightModeKey = 'night_mode';
  static const _homePanelKey = 'home_panel';
  static const _parkingKey = 'parking_spot';
  static const _sidebarSideKey = 'sidebar_side';
  static const _themePreferenceKey = 'theme_preference';

  String pin() {
    final existing = _prefs.getString(_pinKey);
    if (existing != null && RegExp(r'^\d{6}$').hasMatch(existing)) {
      return existing;
    }
    return regeneratePin();
  }

  String regeneratePin() {
    final random = Random.secure();
    final pin = List.generate(6, (_) => random.nextInt(10)).join();
    _prefs.setString(_pinKey, pin);
    return pin;
  }

  String get manualCity => _prefs.getString(_cityKey) ?? '台北';
  double get manualLat => _prefs.getDouble(_latKey) ?? 25.0330;
  double get manualLon => _prefs.getDouble(_lonKey) ?? 121.5654;

  Future<void> setManualPlace({
    required String city,
    required double latitude,
    required double longitude,
  }) async {
    await _prefs.setString(_cityKey, city);
    await _prefs.setDouble(_latKey, latitude);
    await _prefs.setDouble(_lonKey, longitude);
  }

  String get vehicleName {
    final value = _prefs.getString(_vehicleNameKey)?.trim() ?? '';
    return value.isEmpty ? 'MAZDA3' : value;
  }

  Future<void> setVehicleName(String value) async {
    final trimmed = value.trim();
    await _prefs.setString(
      _vehicleNameKey,
      trimmed.isEmpty ? 'MAZDA3' : trimmed,
    );
  }

  String get updateManifestUrl => _prefs.getString(_updateUrlKey)?.trim() ?? '';

  Future<void> setUpdateManifestUrl(String value) {
    return _prefs.setString(_updateUrlKey, value.trim());
  }

  bool get preferBrave => _prefs.getBool(_preferBraveKey) ?? true;

  Future<void> setPreferBrave(bool value) => _prefs.setBool(_preferBraveKey, value);

  List<String> shortcuts() {
    final raw = _prefs.getString(_shortcutsKey);
    if (raw == null || raw.isEmpty) {
      return const ['com.brave.browser'];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const ['com.brave.browser'];
    }
    final packages = decoded.whereType<String>().toList();
    if (!packages.contains('com.brave.browser')) {
      packages.insert(0, 'com.brave.browser');
    }
    return packages;
  }

  SpeedDisplayMode get speedDisplayMode {
    return _prefs.getString(_speedModeKey) == 'tape'
        ? SpeedDisplayMode.tape
        : SpeedDisplayMode.digital;
  }

  Future<void> setSpeedDisplayMode(SpeedDisplayMode mode) {
    return _prefs.setString(
      _speedModeKey,
      mode == SpeedDisplayMode.tape ? 'tape' : 'digital',
    );
  }

  int get speedLimitKmh {
    final value = _prefs.getInt(_speedLimitKey) ?? 0;
    return speedLimitChoices.contains(value) ? value : 0;
  }

  Future<void> setSpeedLimitKmh(int value) {
    return _prefs.setInt(_speedLimitKey, value);
  }

  bool get speedWarningSound => _prefs.getBool(_speedSoundKey) ?? true;

  Future<void> setSpeedWarningSound(bool value) {
    return _prefs.setBool(_speedSoundKey, value);
  }

  bool get nightMode => _prefs.getBool(_nightModeKey) ?? false;

  Future<void> setNightMode(bool value) => _prefs.setBool(_nightModeKey, value);

  HomePanel get homePanel {
    final raw = _prefs.getString(_homePanelKey);
    return HomePanel.values.firstWhere(
      (item) => item.name == raw,
      orElse: () => HomePanel.weather,
    );
  }

  Future<void> setHomePanel(HomePanel panel) {
    return _prefs.setString(_homePanelKey, panel.name);
  }

  ParkingSpot? parkingSpot() {
    final raw = _prefs.getString(_parkingKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ParkingSpot.fromJson(decoded);
      }
      if (decoded is Map) {
        return ParkingSpot.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> setParkingSpot(ParkingSpot? spot) {
    if (spot == null) {
      return _prefs.remove(_parkingKey);
    }
    return _prefs.setString(_parkingKey, jsonEncode(spot.toJson()));
  }

  SidebarSide get sidebarSide {
    return _prefs.getString(_sidebarSideKey) == 'right'
        ? SidebarSide.right
        : SidebarSide.left;
  }

  Future<void> setSidebarSide(SidebarSide side) {
    return _prefs.setString(
      _sidebarSideKey,
      side == SidebarSide.right ? 'right' : 'left',
    );
  }

  ThemePreference get themePreference {
    switch (_prefs.getString(_themePreferenceKey)) {
      case 'light':
        return ThemePreference.light;
      case 'dark':
        return ThemePreference.dark;
      default:
        return ThemePreference.auto;
    }
  }

  Future<void> setThemePreference(ThemePreference preference) {
    return _prefs.setString(_themePreferenceKey, preference.name);
  }

  Future<void> setShortcuts(List<String> packages) async {
    final unique = <String>[];
    for (final item in packages) {
      if (!unique.contains(item)) {
        unique.add(item);
      }
    }
    if (!unique.contains('com.brave.browser')) {
      unique.insert(0, 'com.brave.browser');
    }
    await _prefs.setString(_shortcutsKey, jsonEncode(unique));
  }
}
