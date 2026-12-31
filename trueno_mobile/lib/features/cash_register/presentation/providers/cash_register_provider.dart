import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/features/cash_register/data/datasources/cash_register_remote_datasource.dart';

/// Proveedor de estado de caja.
class CashRegisterProvider extends ChangeNotifier {
  final CashRegisterRemoteDataSource remote;

  List<CashWithdrawalModel> _retiros = [];
  double _totalRetiros = 0;
  bool _isLoading = false;
  String? _error;

  CashRegisterProvider({required this.remote});

  List<CashWithdrawalModel> get retiros => _retiros;
  double get totalRetiros => _totalRetiros;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  /// Abre un turno de caja con monto inicial.
  Future<bool> abrirCaja(double montoInicial) async {
    _setLoading(true);
    _error = null;
    try {
      await remote.abrirCaja(montoInicial);
      return true;
    } catch (e) {
      _error = 'Error al abrir caja: ${e.toString()}';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Cierra el turno de caja actual.
  Future<bool> cerrarCaja() async {
    _setLoading(true);
    _error = null;
    try {
      await remote.cerrarCaja();
      return true;
    } catch (e) {
      _error = 'Error al cerrar caja: ${e.toString()}';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Registra un retiro de efectivo.
  Future<bool> registrarRetiro(double monto, String categoria, String motivo) async {
    _setLoading(true);
    _error = null;
    try {
      await remote.registrarRetiro(monto, categoria, motivo);
      await cargarRetiros();
      return true;
    } catch (e) {
      _error = 'Error al registrar retiro: ${e.toString()}';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Carga los retiros de los últimos 30 días.
  Future<void> cargarRetiros() async {
    _setLoading(true);
    _error = null;
    try {
      final ahora = DateTime.now();
      final hace30 = ahora.subtract(const Duration(days: 30));
      _retiros = await remote.listarRetiros(fechaDesde: hace30, fechaHasta: ahora);
      _totalRetiros = _retiros.fold(0.0, (sum, r) => sum + r.monto);
    } catch (e) {
      _error = 'Error al cargar retiros: ${e.toString()}';
    } finally {
      _setLoading(false);
    }
  }
}

CashRegisterProvider crearCashRegisterProvider() {
  return CashRegisterProvider(
    remote: CashRegisterRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
}
