import 'package:flutter/foundation.dart';

import '../../../data/services/config_service.dart';
import '../../../domain/models/app_config.dart';

final class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this.store);
  final ConfigStore store;
  AppConfig config = AppConfig.environment();
  bool recovered = false;
  bool busy = false;
  bool saveFailed = false;
  Future<void> load() async {
    try {
      final loaded = await store.load();
      final env = AppConfig.environment();
      if (loaded == null) {
        config = env;
      } else {
        config = loaded.copyWith(
          supabaseUrl: loaded.supabaseUrl.isEmpty
              ? env.supabaseUrl
              : loaded.supabaseUrl,
          publishableKey: loaded.publishableKey.isEmpty
              ? env.publishableKey
              : loaded.publishableKey,
        );
      }
    } on Object {
      config = AppConfig.environment();
      recovered = true;
    }
    notifyListeners();
  }

  Future<bool> save(AppConfig next) async {
    busy = true;
    saveFailed = false;
    notifyListeners();
    try {
      // Validate even when a caller bypasses the form.
      final validated = AppConfig.fromJson(next.toJson());
      if (!validated.demo && !validated.liveReady) {
        throw const FormatException('Missing config');
      }
      await store.save(validated);
      config = validated;
      recovered = false;
      return true;
    } on Object {
      saveFailed = true;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
