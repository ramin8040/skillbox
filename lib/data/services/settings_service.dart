import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists lightweight user preferences and sync metadata.
class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  static const _kThemeMode = 'theme_mode';
  static const _kStarterSeeded = 'starter_seeded';
  static const _kLockEnabled = 'lock_enabled';
  static const _kBiometricEnabled = 'biometric_enabled';
  static const _kSafTreeUri = 'saf_tree_uri';
  static const _kSafFolderName = 'saf_folder_name';
  static const _kLastSyncAt = 'last_sync_at';

  ThemeMode get themeMode {
    final raw = _prefs.getString(_kThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_kThemeMode, mode.name);
  }

  bool get isStarterSeeded => _prefs.getBool(_kStarterSeeded) ?? false;

  Future<void> setStarterSeeded(bool value) async {
    await _prefs.setBool(_kStarterSeeded, value);
  }

  bool get isLockEnabled => _prefs.getBool(_kLockEnabled) ?? false;

  Future<void> setLockEnabled(bool value) async {
    await _prefs.setBool(_kLockEnabled, value);
  }

  bool get isBiometricEnabled => _prefs.getBool(_kBiometricEnabled) ?? false;

  Future<void> setBiometricEnabled(bool value) async {
    await _prefs.setBool(_kBiometricEnabled, value);
  }

  String? get safTreeUri => _prefs.getString(_kSafTreeUri);

  String? get safFolderName => _prefs.getString(_kSafFolderName);

  Future<void> setSafFolder({required String? uri, required String? name}) async {
    if (uri == null || uri.isEmpty) {
      await _prefs.remove(_kSafTreeUri);
      await _prefs.remove(_kSafFolderName);
    } else {
      await _prefs.setString(_kSafTreeUri, uri);
      await _prefs.setString(_kSafFolderName, name ?? 'پوشه انتخابی');
    }
  }

  DateTime? get lastSyncAt {
    final ms = _prefs.getInt(_kLastSyncAt);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastSyncAt(DateTime time) async {
    await _prefs.setInt(_kLastSyncAt, time.millisecondsSinceEpoch);
  }
}
