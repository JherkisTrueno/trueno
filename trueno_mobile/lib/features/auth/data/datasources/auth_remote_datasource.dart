import 'package:dio/dio.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/auth/data/models/user_model.dart';
import 'package:trueno_mobile/features/auth/domain/entities/login_result_entity.dart';
import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

/// Datasource remoto de autenticación (llama a la API FastAPI).
abstract class AuthRemoteDataSource {
  Future<LoginResultEntity> login(String username, String password);
  Future<UserEntity> getMe();
  Future<UserEntity> actualizarPerfil({String? nombre, String? telefono});
}

/// Implementación del datasource remoto usando Dio.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;

  AuthRemoteDataSourceImpl(this.dio);

  @override
  Future<LoginResultEntity> login(String username, String password) async {
    try {
      final response = await dio.post(
        '/auth/login',
        data: {'username': username, 'password': password},
      );
      final responseData = response.data as Map<String, dynamic>;
      final token = responseData['access_token'] as String;
      final user =
          UserModel.fromJson(responseData['usuario'] as Map<String, dynamic>).toEntity();
      return LoginResultEntity(token: token, user: user);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<UserEntity> getMe() async {
    try {
      final response = await dio.get('/auth/me');
      return UserModel.fromJson(response.data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<UserEntity> actualizarPerfil({String? nombre, String? telefono}) async {
    try {
      final response = await dio.patch(
        '/auth/perfil',
        data: {
          if (nombre != null) 'nombre': nombre,
          if (telefono != null) 'telefono': telefono,
        },
      );
      return UserModel.fromJson(response.data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  AppFailure _mapError(DioException e) {
    switch (e.response?.statusCode) {
      case 401:
        return AuthFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Usuario o contraseña incorrectos.',
          statusCode: e.response?.statusCode,
        );
      case 403:
        return AuthFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'No autorizado.',
          statusCode: e.response?.statusCode,
        );
      case 404:
        return NotFoundFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Recurso no encontrado.',
          statusCode: e.response?.statusCode,
        );
      default:
        return ServerFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Error del servidor.',
          statusCode: e.response?.statusCode,
        );
    }
  }
}
