import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class FuelStore {
  FuelStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'fuel_fills';

  List<FuelFill> load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return [];
    }
    return decoded
        .whereType<Map>()
        .map((item) => FuelFill.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> save(List<FuelFill> fills) async {
    final encoded = jsonEncode(fills.map((item) => item.toJson()).toList());
    await _prefs.setString(_key, encoded);
  }
}
