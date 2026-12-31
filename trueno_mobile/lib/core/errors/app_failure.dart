/// Tipos de fallo de la aplicación.
/// Usados para representar errores de dominio y datos sin lanzar excepciones.
abstract class AppFailure {
  final String message;
  final int? statusCode;

  const AppFailure({required this.message, this.statusCode});

  @override
  String toString() => '$runtimeType: $message (status: $statusCode)';
}

/// Fallo de autenticación (401, credenciales inválidas).
class AuthFailure extends AppFailure {
  const AuthFailure({required String message, int? statusCode})
      : super(message: message, statusCode: statusCode);
}

/// Fallo de validación de entrada (400).
class ValidationFailure extends AppFailure {
  const ValidationFailure({required String message, int? statusCode})
      : super(message: message, statusCode: statusCode);
}

/// Fallo de recurso no encontrado (404).
class NotFoundFailure extends AppFailure {
  const NotFoundFailure({required String message, int? statusCode})
      : super(message: message, statusCode: statusCode);
}

/// Fallo de servidor (500, 503).
class ServerFailure extends AppFailure {
  const ServerFailure({required String message, int? statusCode})
      : super(message: message, statusCode: statusCode);
}

/// Fallo de conectividad (sin red).
class ConnectionFailure extends AppFailure {
  const ConnectionFailure({required String message}) : super(message: message);
}

/// Fallo de caché local.
class CacheFailure extends AppFailure {
  const CacheFailure({required String message}) : super(message: message);
}

/// Fallo de escáner / cámara.
class ScannerFailure extends AppFailure {
  const ScannerFailure({required String message}) : super(message: message);
}

/// Fallo de impresión Bluetooth (postergado).
class PrintingFailure extends AppFailure {
  const PrintingFailure({required String message}) : super(message: message);
}
