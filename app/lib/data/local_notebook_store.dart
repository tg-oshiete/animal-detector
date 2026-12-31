import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notebook.dart';
import 'notebook_codec.dart';
import 'storage_guard.dart'
    if (dart.library.js_interop) 'storage_guard_web.dart';

/// A single replacement keeps the log and episode snapshots together even
/// if a quota error prevents the new value being stored.
class LocalNotebookStore implements NotebookStore {
  LocalNotebookStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'animal_detector.notebook';
  final SharedPreferencesAsync _preferences;
  String? _lastRead;
  bool _ready = false;
  bool _busy = false;

  Future<String?> _raw() async {
    final raw = await _preferences.getString(key);
    if (raw == null) checkMissingKey(key);
    return raw;
  }

  @override
  Future<Notebook> read() async {
    if (_busy) throw StateError('Хранилище занято');
    _busy = true;
    _ready = false;
    try {
      final raw = await _raw();
      final value = raw == null ? const Notebook() : decodeNotebook(raw);
      _lastRead = raw;
      _ready = true;
      return value;
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> write(Notebook value) async {
    if (_busy) throw StateError('Хранилище занято');
    if (!_ready) throw StateError('Сначала прочитайте историю');
    _busy = true;
    try {
      final next = encodeNotebook(value);
      final current = await _raw();
      if (current != next) {
        if (current != _lastRead) {
          throw StateError('История изменилась. Откройте приложение заново.');
        }
        await _preferences.setString(key, next);
        if (await _raw() != next) {
          throw StateError('Не удалось проверить запись');
        }
      }
      _lastRead = next;
    } finally {
      _busy = false;
    }
  }
}
