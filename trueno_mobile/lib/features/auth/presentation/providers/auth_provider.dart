import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/auth/domain/entities/login_result_entity.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:trueno_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:trueno_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:trueno_mobile/features/auth/domain/repositories/auth_repository.dart';

/// Proveedor de estado de autenticación.
class AuthProvider extends ChangeNotifier {
  final AuthRepository repository;
  final LoginUseCase loginUseCase;
  final LogoutUseCase logoutUseCase;

  UserEntity? _user;
  bool _isLoading = false;
  AppFailure? _error;
  bool _isAuthenticated = false;
  bool _biometricEnabled = false;

  AuthProvider({
    required this.repository,
    required this.loginUseCase,
    required this.logoutUseCase,
  });

  UserEntity? get user => _user;
  bool get isLoading => _isLoading;
  AppFailure? get error => _error;
  bool get isAuthenticated => _isAuthenticated && _user != null;
  bool get biometricEnabled => _biometricEnabled;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(AppFailure? error) {
    _error = error;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _setLoading(true);
    _setError(null);
    try {
      final result = await loginUseCase(username.trim(), password);
      _user = result.user;
      _isAuthenticated = true;
      _setLoading(false);
      notifyListeners();
      return true;
    } on AppFailure catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al iniciar sesión'));
      _setLoading(false);
      return false;
    }
  }

  /// Actualiza el perfil del usuario (nombre y teléfono).
  /// Refresca el usuario local para que las vistas (saludo, perfil) se actualicen.
  Future<bool> actualizarPerfil({String? nombre, String? telefono}) async {
    _setLoading(true);
    _setError(null);
    try {
      final userActualizado = await repository.actualizarPerfil(
        nombre: nombre,
        telefono: telefono,
      );
      _user = userActualizado;
      _setLoading(false);
      notifyListeners();
      return true;
    } on AppFailure catch (e) {
      _setError(e);
      _setLoading(false);
      return false;
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al actualizar el perfil'));
      _setLoading(false);
      return false;
    }
  }

  /// Carga la sesión guardada al iniciar la app (token + usuario).
  /// Restaura el estado de autenticación si hay una sesión válida.
  Future<void> loadSession() async {
    _setLoading(true);
    try {
      final isAuthenticated = await repository.isAuthenticated();
      if (isAuthenticated) {
        _user = await repository.getCurrentUser();
        _isAuthenticated = _user != null;
        _biometricEnabled = await repository.isBiometricEnabled();
      }
    } catch (_) {
      // Si falla la carga de sesión, continuar como no autenticado
      _isAuthenticated = false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await logoutUseCase();
    _user = null;
    _isAuthenticated = false;
    _error = null;
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    notifyListeners();
  }

  /// Verifica si la biometría está habilitada en la app (desde secure_storage).
  Future<bool> isBiometricEnabled() async {
    final repo = GetIt.instance<AuthRepository>();
    return await repo.isBiometricEnabled();
  }

  /// Guarda el flag de biometría en secure_storage vía repository.
  Future<void> persistBiometricEnabled(bool enabled) async {
    final repo = GetIt.instance<AuthRepository>();
    await repo.setBiometricEnabled(enabled);
    _biometricEnabled = enabled;
    notifyListeners();
  }
}
