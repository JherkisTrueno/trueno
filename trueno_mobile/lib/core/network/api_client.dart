import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/core/storage/secure_storage.dart';

/// Cliente HTTP configurado con interceptores de auth, logging y manejo de errores.
class ApiClient {
  ApiClient._();

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConstants.apiBaseUrl,
    connectTimeout: const Duration(seconds: AppConstants.httpTimeoutSeconds),
    receiveTimeout: const Duration(seconds: AppConstants.httpTimeoutSeconds),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ),);

  static Dio get instance => _dio;

  /// Inicializa interceptores (llamado una vez en setupLocator)
  static void init(SecureStorage secureStorage) {
    // Registrar Dio en el service locator
    GetIt.instance.registerLazySingleton(() => _dio);
    // Interceptor: inyectar Bearer token
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await secureStorage.readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Reintento automático en 401 (una sola vez)
        if (error.response?.statusCode == 401) {
          final opts = error.requestOptions;
          // Evitar bucle infinito: solo reintentar si no es login
          if (!opts.path.contains('/auth/login')) {
            try {
              final token = await secureStorage.readToken();
              if (token != null && token.isNotEmpty) {
                opts.headers['Authorization'] = 'Bearer $token';
                final retry = await _dio.fetch(opts);
                return handler.resolve(retry);
              }
            } catch (_) {}
          }
        }
        // Mapear errores de Dio a AppFailure
        final failure = _mapDioError(error);
        return handler.reject(DioException(
          requestOptions: error.requestOptions,
          error: failure,
          response: error.response,
          type: error.type,
        ),);
      },
    ),);

    // Interceptor: logging solo en modo debug (evita loggear datos sensibles en producción)
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
        ),
      );
    }
  }

  static AppFailure _mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ConnectionFailure(message: 'Tiempo de espera agotado');
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final detail = error.response?.data is Map
            ? (error.response!.data as Map)['detail']?.toString()
            : null;
        switch (status) {
          case 401:
            return AuthFailure(
              message: detail ?? 'Usuario o contraseña incorrectos.',
              statusCode: status,
            );
          case 403:
            return AuthFailure(
              message: detail ?? 'No autorizado.',
              statusCode: status,
            );
          case 404:
            return NotFoundFailure(
              message: detail ?? 'Recurso no encontrado.',
              statusCode: status,
            );
          case 400:
            return ValidationFailure(
              message: detail ?? 'Error de validación.',
              statusCode: status,
            );
          default:
            return ServerFailure(
              message: detail ?? 'Error del servidor.',
              statusCode: status,
            );
        }
      case DioExceptionType.cancel:
        return const ConnectionFailure(message: 'Solicitud cancelada');
      default:
        return ConnectionFailure(
          message: error.message ?? 'Error de conexión.',
        );
    }
  }
}
