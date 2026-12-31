import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/auth/domain/entities/login_result_entity.dart';
import 'package:trueno_mobile/features/auth/domain/repositories/auth_repository.dart';

/// Caso de uso: iniciar sesión.
class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase(this.repository);

  /// Ejecuta el login. Retorna [LoginResultEntity] (token + usuario) o lanza [AppFailure].
  Future<LoginResultEntity> call(String username, String password) async {
    try {
      return await repository.login(username, password);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al iniciar sesión');
    }
  }
}
