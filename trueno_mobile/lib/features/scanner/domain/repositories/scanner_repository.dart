import 'package:trueno_mobile/features/scanner/domain/entities/scan_result_entity.dart';

/// Contrato del repositorio de escáner de códigos de barras.
abstract class ScannerRepository {
  /// Escanea un código de barras usando la cámara del dispositivo.
  /// Retorna el código detectado o null si el usuario cancela.
  Future<ScanResultEntity?> escanearCodigo();

  /// Valida si un código de barras tiene un formato soportado.
  bool esFormatoValido(String codigo);
}
