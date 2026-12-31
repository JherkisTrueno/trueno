import 'package:trueno_mobile/features/scanner/domain/entities/scan_result_entity.dart';
import 'package:trueno_mobile/features/scanner/domain/repositories/scanner_repository.dart';

/// Tipos de formato de código de barras soportados.
enum CodigoBarrasFormato {
  ean13,
  upcA,
  code128,
  code39,
  qrCode,
  desconocido,
}

/// Implementación del repositorio de escáner.
/// La lógica de cámara vive en ScannerPage (UI); este repository valida
/// y normaliza el código escaneado.
class ScannerRepositoryImpl implements ScannerRepository {
  /// Callback opcional para inyectar el escaneo real desde la UI.
  final Future<ScanResultEntity?> Function()? escanearCallback;

  ScannerRepositoryImpl({this.escanearCallback});

  @override
  Future<ScanResultEntity?> escanearCodigo() async {
    if (escanearCallback != null) {
      return await escanearCallback!();
    }
    // Por defecto retorna null (debe usarse ScannerPage en la UI)
    return null;
  }

  @override
  bool esFormatoValido(String codigo) {
    // Un código válido no está vacío y tiene al menos 3 caracteres
    if (codigo.isEmpty || codigo.length < 3) return false;
    // Permite alfanumérico y algunos símbolos comunes en códigos de barras
    final regex = RegExp(r'^[A-Za-z0-9\-_.]+$');
    return regex.hasMatch(codigo);
  }

  /// Normaliza un código escaneado (elimina espacios, mayúsculas si es necesario).
  String normalizarCodigo(String codigo) {
    return codigo.trim();
  }

  /// Detecta el formato aproximado basado en la longitud y contenido.
  CodigoBarrasFormato detectarFormato(String codigo) {
    final len = codigo.length;
    if (len == 13) return CodigoBarrasFormato.ean13;
    if (len == 12) return CodigoBarrasFormato.upcA;
    if (len >= 6 && RegExp(r'^[A-Z0-9]+$').hasMatch(codigo)) {
      return CodigoBarrasFormato.code128;
    }
    if (RegExp(r'^[A-Z0-9]{3,}$').hasMatch(codigo)) {
      return CodigoBarrasFormato.code39;
    }
    return CodigoBarrasFormato.desconocido;
  }
}
