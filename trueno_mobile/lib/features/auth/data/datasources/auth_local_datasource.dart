import 'dart:convert';

import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/core/storage/secure_storage.dart';
import 'package:trueno_mobile/features/auth/data/models/user_model.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

/// Datasource local de autenticación (almacenamiento seguro del dispositivo).
abstract class AuthLocalDataSource {
  Future<void> saveSession(String token, UserEntity user);
  Future<UserEntity?> getSession();
  Future<bool> hasToken();
  Future<String?> getToken();
  Future<void> clearSession();
  Future<bool> isBiometricEnabled();
  Future<void> setBiometricEnabled(bool enabled);
}

/// Implementación del datasource local usando flutter_secure_storage.
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SecureStorage secureStorage;

  AuthLocalDataSourceImpl(this.secureStorage);

  @override
  Future<void> saveSession(String token, UserEntity user) async {
    await secureStorage.writeToken(token);
    final userJson = jsonEncode(UserModel.fromEntity(user).toJson());
    await secureStorage.writeUser(userJson);
  }

  @override
  Future<UserEntity?> getSession() async {
    final userJson = await secureStorage.readUser();
    if (userJson == null || userJson.isEmpty) return null;
    try {
      final map = jsonDecode(userJson) as Map<String, dynamic>;
      return UserModel.fromJson(map).toEntity();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> hasToken() async {
    final token = await secureStorage.readToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<String?> getToken() async {
    return await secureStorage.readToken();
  }

  @override
  Future<void> clearSession() async {
    await secureStorage.clearSession();
  }

  @override
  Future<bool> isBiometricEnabled() async {
    return await secureStorage.readBiometricEnabled();
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    await secureStorage.writeBiometricEnabled(enabled);
  }
}
