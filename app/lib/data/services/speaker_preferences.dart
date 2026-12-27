import 'package:shared_preferences/shared_preferences.dart';

/// Device-local display preference. Never part of the shared project data.
final class SpeakerPreferences {
  const SpeakerPreferences([this._preferences]);

  final SharedPreferencesAsync? _preferences;

  String _key(String project, String account) =>
      'vtrans.my_speaker.v1.${Uri.encodeComponent(project)}.${Uri.encodeComponent(account)}';

  Future<String?> load(String project, String account) async {
    try {
      return await (_preferences ?? SharedPreferencesAsync()).getString(
        _key(project, account),
      );
    } on Object {
      // Disabled browser storage must not prevent opening the project.
      return null;
    }
  }

  Future<void> save(String project, String account, String? id) async {
    final storage = _preferences ?? SharedPreferencesAsync();
    final key = _key(project, account);
    if (id == null) {
      await storage.remove(key);
    } else {
      await storage.setString(key, id);
    }
  }
}
