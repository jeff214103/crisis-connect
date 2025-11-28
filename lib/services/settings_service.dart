import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_settings.dart';

class SettingsService {
  static const String _keyUserSettings = 'user_settings';

  Future<void> saveSettings(UserSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(settings.toJson());
    await prefs.setString(_keyUserSettings, jsonString);
  }

  Future<UserSettings?> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyUserSettings);
    if (jsonString != null) {
      try {
        final jsonMap = jsonDecode(jsonString);
        return UserSettings.fromJson(jsonMap);
      } catch (e) {
        // Handle corruption or format change
        return null;
      }
    }
    return null;
  }

  Future<void> clearSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserSettings);
  }
}
