import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/features/scanner/data/repositories/scanner_repository_impl.dart';
import 'package:trueno_mobile/features/scanner/domain/entities/scan_result_entity.dart';
import 'package:trueno_mobile/features/scanner/domain/repositories/scanner_repository.dart';
import 'package:trueno_mobile/features/scanner/domain/usecases/escaneear_codigo_usecase.dart';

/// Proveedor de estado para el escáner de códigos de barras.
class ScannerProvider extends ChangeNotifier {
  final EscanearCodigoUseCase _escanearCodigoUseCase;

  ScanResultEntity? _ultimoResultado;
  bool _isEscaneando = false;
  String? _error;

  ScannerProvider({required EscanearCodigoUseCase escanearCodigoUseCase})
      : _escanearCodigoUseCase = escanearCodigoUseCase;

  ScanResultEntity? get ultimoResultado => _ultimoResultado;
  bool get isEscaneando => _isEscaneando;
  String? get error => _error;

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  /// Ejecuta el escaneo de código de barras.
  /// Retorna el resultado o null si se canceló.
  Future<ScanResultEntity?> escanear() async {
    _isEscaneando = true;
    _setError(null);
    notifyListeners();

    try {
      final resultado = await _escanearCodigoUseCase();
      _ultimoResultado = resultado;
      _isEscaneando = false;
      notifyListeners();
      return resultado;
    } catch (e) {
      _isEscaneando = false;
      _setError(e.toString());
      notifyListeners();
      return null;
    }
  }

  /// Limpia el último resultado.
  void limpiarResultado() {
    _ultimoResultado = null;
    _error = null;
    notifyListeners();
  }
}

/// Crea el provider del escáner con sus dependencias.
ScannerProvider crearScannerProvider() {
  final repository = ScannerRepositoryImpl();
  return ScannerProvider(
    escanearCodigoUseCase: EscanearCodigoUseCase(repository),
  );
}
