import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';

/// Wrapper sobre flutter_secure_storage para tokens y datos sensibles.
///
/// En Android/iOS usa el almacenamiento seguro del dispositivo (Keystore/Keychain).
/// En Linux/desktop usa un fallback en memoria (solo para pruebas de UI,
/// el token NO se persiste entre sesiones en desktop).
class SecureStorage {
  SecureStorage._();

  static final SecureStorage _instance = SecureStorage._();
  factory SecureStorage() => _instance;

  /// Flag para saber si estamos en desktop (Linux) donde flutter_secure_storage
  /// puede crashear si no hay secret service (KWallet/GNOME Keyring).
  final bool _isDesktop = Platform.isLinux || Platform.isMacOS || Platform.isWindows;

  /// Fallback en memoria para desktop (no persiste entre sesiones).
  final Map<String, String> _memoryStorage = {};

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  /// Guarda el token JWT
  Future<void> writeToken(String token) async {
    await _write(SecureStorageKeys.jwtToken, token);
  }

  /// Lee el token JWT
  Future<String?> readToken() async {
    return await _read(SecureStorageKeys.jwtToken);
  }

  /// Elimina el token JWT
  Future<void> deleteToken() async {
    await _delete(SecureStorageKeys.jwtToken);
  }

  /// Guarda el usuario serializado como JSON
  Future<void> writeUser(String userJson) async {
    await _write(SecureStorageKeys.userJson, userJson);
  }

  /// Lee el usuario serializado como JSON
  Future<String?> readUser() async {
    return await _read(SecureStorageKeys.userJson);
  }

  /// Elimina el usuario
  Future<void> deleteUser() async {
    await _delete(SecureStorageKeys.userJson);
  }

  /// Guarda flag de biometría habilitada
  Future<void> writeBiometricEnabled(bool enabled) async {
    await _write(SecureStorageKeys.biometricEnabled, enabled.toString());
  }

  /// Lee flag de biometría habilitada
  Future<bool> readBiometricEnabled() async {
    final val = await _read(SecureStorageKeys.biometricEnabled);
    return val == 'true';
  }

  /// Borra toda la sesión (logout)
  Future<void> clearSession() async {
    if (_isDesktop) {
      _memoryStorage.clear();
      return;
    }
    await _storage.deleteAll();
  }

  // === Helpers con fallback para desktop ===

  Future<void> _write(String key, String value) async {
    if (_isDesktop) {
      _memoryStorage[key] = value;
      return;
    }
    await _storage.write(key: key, value: value);
  }

  Future<String?> _read(String key) async {
    if (_isDesktop) {
      return _memoryStorage[key];
    }
    return await _storage.read(key: key);
  }

  Future<void> _delete(String key) async {
    if (_isDesktop) {
      _memoryStorage.remove(key);
      return;
    }
    await _storage.delete(key: key);
  }
}
