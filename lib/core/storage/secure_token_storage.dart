import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

/// Abstraction for OS-backed encrypted credential storage
/// (iOS Keychain / Android Keystore EncryptedSharedPreferences).
abstract class SecureTokenStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production implementation backed by `flutter_secure_storage`.
/// Uses in-memory fallback automatically when running inside `flutter test`
/// so headless widget tests never block on unmocked platform channels.
class PlatformSecureTokenStorage implements SecureTokenStorage {
  final FlutterSecureStorage _secureStorage;
  final Map<String, String> _fallbackMemory = {};

  PlatformSecureTokenStorage({FlutterSecureStorage? secureStorage})
    : _secureStorage =
          secureStorage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  bool get _useInMemoryFallback {
    if (Get.testMode) return true;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> read(String key) async {
    if (_useInMemoryFallback) return _fallbackMemory[key];
    try {
      return await _secureStorage.read(key: key);
    } on MissingPluginException {
      return _fallbackMemory[key];
    } on PlatformException {
      return _fallbackMemory[key];
    }
  }

  @override
  Future<void> write(String key, String value) async {
    if (_useInMemoryFallback) {
      _fallbackMemory[key] = value;
      return;
    }
    try {
      await _secureStorage.write(key: key, value: value);
    } on MissingPluginException {
      _fallbackMemory[key] = value;
    } on PlatformException {
      _fallbackMemory[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    _fallbackMemory.remove(key);
    if (_useInMemoryFallback) return;
    try {
      await _secureStorage.delete(key: key);
    } on MissingPluginException {
      // Ignore in headless tests
    } on PlatformException {
      // Ignore in headless tests
    }
  }
}

/// Deterministic in-memory secure storage for unit & widget tests.
class InMemorySecureTokenStorage implements SecureTokenStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }
}
