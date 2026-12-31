import 'package:trueno_mobile/features/scanner/domain/entities/scan_result_entity.dart';
import 'package:trueno_mobile/features/scanner/domain/repositories/scanner_repository.dart';

/// Caso de uso: escanear código de barras.
class EscanearCodigoUseCase {
  final ScannerRepository repository;

  EscanearCodigoUseCase(this.repository);

  Future<ScanResultEntity?> call() async {
    return await repository.escanearCodigo();
  }
}
