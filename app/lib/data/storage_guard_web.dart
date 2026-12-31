import 'dart:js_interop';

@JS('localStorage.getItem')
external String? _getItem(String key);

// shared_preferences_web returns null for a malformed outer JSON string as
// well as a missing item. Only the second case is an empty notebook.
void checkMissingKey(String key) {
  if (_getItem(key) != null) {
    throw const FormatException('Не удалось прочитать данные браузера');
  }
}
