import 'package:trueno_mobile/features/auth/domain/entities/login_result_entity.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

/// Contrato del repositorio de autenticación.
abstract class AuthRepository {
  /// Inicia sesión con usuario y contraseña.
  /// Guarda la sesión (token + usuario) en el almacenamiento local.
  Future<LoginResultEntity> login(String username, String password);

  /// Actualiza el perfil del usuario autenticado (nombre y teléfono).
  /// Retorna el usuario actualizado y lo persiste localmente.
  Future<UserEntity> actualizarPerfil({String? nombre, String? telefono});

  /// Obtiene el usuario actual desde el token guardado.
  Future<UserEntity?> getCurrentUser();

  /// Verifica si hay un token válido guardado.
  Future<bool> isAuthenticated();

  /// Cierra sesión y borra datos locales.
  Future<void> logout();

  /// Verifica si la biometría está disponible en el dispositivo.
  Future<bool> canCheckBiometrics();

  /// Obtiene los tipos de biometría disponibles.
  Future<List<String>> getAvailableBiometrics();

  /// Autentica al usuario mediante biometría del dispositivo.
  Future<bool> authenticateWithBiometrics({
    required String localizedReason,
  });

  /// Guarda el flag de biometría habilitada.
  Future<void> setBiometricEnabled(bool enabled);

  /// Lee si la biometría está habilitada para la app.
  Future<bool> isBiometricEnabled();
}
