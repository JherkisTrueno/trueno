import 'package:local_auth/local_auth.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:trueno_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:trueno_mobile/features/auth/domain/entities/login_result_entity.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:trueno_mobile/features/auth/domain/repositories/auth_repository.dart';

/// Implementación del repositorio de autenticación.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  Future<LoginResultEntity> login(String username, String password) async {
    try {
      final result = await remoteDataSource.login(username, password);
      // Guardar la sesión (token + usuario) en el almacenamiento local
      await localDataSource.saveSession(result.token, result.user);
      return result;
    } on AppFailure {
      rethrow;
    }
  }

  @override
  Future<UserEntity> actualizarPerfil({String? nombre, String? telefono}) async {
    try {
      final user = await remoteDataSource.actualizarPerfil(
        nombre: nombre,
        telefono: telefono,
      );
      // Actualizar la sesión local con el usuario actualizado (mantiene el token)
      final tokenActual = await localDataSource.getToken();
      if (tokenActual != null && tokenActual.isNotEmpty) {
        await localDataSource.saveSession(tokenActual, user);
      }
      return user;
    } on AppFailure {
      rethrow;
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    return await localDataSource.getSession();
  }

  @override
  Future<bool> isAuthenticated() async {
    return await localDataSource.hasToken();
  }

  @override
  Future<void> logout() async {
    await localDataSource.clearSession();
  }

  @override
  Future<bool> canCheckBiometrics() async {
    return await _localAuth.canCheckBiometrics;
  }

  @override
  Future<List<String>> getAvailableBiometrics() async {
    final available = await _localAuth.getAvailableBiometrics();
    return available.map((b) => b.toString()).toList();
  }

  @override
  Future<bool> authenticateWithBiometrics({
    required String localizedReason,
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    await localDataSource.setBiometricEnabled(enabled);
  }

  @override
  Future<bool> isBiometricEnabled() async {
    return await localDataSource.isBiometricEnabled();
  }
}
