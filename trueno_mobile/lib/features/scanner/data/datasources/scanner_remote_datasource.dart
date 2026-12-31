import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:trueno_mobile/features/scanner/domain/entities/scan_result_entity.dart';

/// Datasource del escáner usando mobile_scanner (Google ML Kit).
abstract class ScannerRemoteDataSource {
  Future<ScanResultEntity?> escanearCodigo();
}

/// Implementación del datasource usando mobile_scanner.
class ScannerRemoteDataSourceImpl implements ScannerRemoteDataSource {
  @override
  Future<ScanResultEntity?> escanearCodigo() async {
    // mobile_scanner se usa en la UI (ScannerPage), este datasource
    // se mantiene como abstracción para futuras integraciones (ej: escáner USB).
    // Por ahora delega en la página de escáner.
    throw UnimplementedError('Usar ScannerPage directamente para escaneo por cámara');
  }
}
