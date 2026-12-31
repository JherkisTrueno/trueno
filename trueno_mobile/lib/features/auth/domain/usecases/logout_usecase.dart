import 'package:trueno_mobile/features/auth/domain/repositories/auth_repository.dart';

/// Caso de uso: cerrar sesión.
class LogoutUseCase {
  final AuthRepository repository;

  LogoutUseCase(this.repository);

  Future<void> call() async {
    await repository.logout();
  }
}
