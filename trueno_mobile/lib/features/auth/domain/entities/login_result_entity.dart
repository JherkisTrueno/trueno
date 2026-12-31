import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

/// Resultado de un login exitoso: token JWT + datos del usuario.
class LoginResultEntity {
  final String token;
  final UserEntity user;

  const LoginResultEntity({
    required this.token,
    required this.user,
  });
}
