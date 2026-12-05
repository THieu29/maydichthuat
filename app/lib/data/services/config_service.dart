import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_config.dart';

abstract interface class ConfigStore {
  Future<AppConfig?> load();
  Future<void> save(AppConfig config);
}

final class ConfigService implements ConfigStore {
  ConfigService({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'vtrans.config.v1';
  @override
  Future<AppConfig?> load() async {
    final raw = await _preferences.getString(key);
    if (raw == null) return null;
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid config');
    }
    return AppConfig.fromJson(json);
  }

  @override
  Future<void> save(AppConfig config) =>
      _preferences.setString(key, jsonEncode(config.toJson()));
}
