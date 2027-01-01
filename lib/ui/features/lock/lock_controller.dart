import 'package:flutter/foundation.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/services/security_service.dart';
import 'package:skillbox/data/services/settings_service.dart';

/// Coordinates app lock state, PIN/Biometric authentication, and locked widget copy requests.
class LockController extends ChangeNotifier {
  LockController({
    required this._settings,
    required this._security,
    required this._library,
  }) {
    _locked = _settings.isLockEnabled;
  }

  final SettingsService _settings;
  final SecurityService _security;
  final LibraryRepository _library;

  bool _locked = false;
  bool _biometricAvailable = false;
  String? _pendingWidgetPromptId;

  bool get isLockEnabled => _settings.isLockEnabled;
  bool get isBiometricEnabled => _settings.isBiometricEnabled;
  bool get isLocked => _settings.isLockEnabled && _locked;
  bool get biometricAvailable => _biometricAvailable;
  String? get pendingWidgetPromptId => _pendingWidgetPromptId;

  Future<void> initialize() async {
    _biometricAvailable = await _security.canUseBiometrics();
    if (_settings.isLockEnabled) {
      final hasPin = await _security.hasPin();
      if (!hasPin) {
        await _settings.setLockEnabled(false);
        _locked = false;
      } else {
        _locked = true;
      }
    }
    notifyListeners();
  }

  void setPendingWidgetPromptId(String? promptId) {
    if (promptId == null || promptId.isEmpty) return;
    _pendingWidgetPromptId = promptId;
    notifyListeners();
  }

  String? consumePendingWidgetPromptId() {
    final id = _pendingWidgetPromptId;
    _pendingWidgetPromptId = null;
    return id;
  }

  void lockIfEnabled() {
    if (_settings.isLockEnabled && !_locked) {
      _locked = true;
      notifyListeners();
    }
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await _security.verifyPin(pin);
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!_settings.isBiometricEnabled) return false;
    final ok = await _security.authenticateWithBiometrics();
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> enableLockWithPin(String pin) async {
    await _security.setPin(pin);
    await _settings.setLockEnabled(true);
    _locked = false;
    await _library.syncWidget();
    notifyListeners();
  }

  Future<void> updatePin(String pin) async {
    await _security.setPin(pin);
    notifyListeners();
  }

  Future<void> disableLock() async {
    await _settings.setLockEnabled(false);
    await _settings.setBiometricEnabled(false);
    await _security.clearPin();
    _locked = false;
    await _library.syncWidget();
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled && !await _security.canUseBiometrics()) {
      return;
    }
    await _settings.setBiometricEnabled(enabled);
    notifyListeners();
  }
}
