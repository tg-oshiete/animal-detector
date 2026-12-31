import 'package:shared_preferences/shared_preferences.dart';

class AppearanceStore {
  final _preferences = SharedPreferencesAsync();
  static const _key = 'animal_detector.palette';

  Future<String?> read() => _preferences.getString(_key);
  Future<void> write(String value) => _preferences.setString(_key, value);
}
