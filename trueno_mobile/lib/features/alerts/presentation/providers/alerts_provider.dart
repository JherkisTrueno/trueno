import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/features/alerts/data/datasources/alerts_remote_datasource.dart';

/// Proveedor de estado de alertas de inventario.
class AlertsProvider extends ChangeNotifier {
  final AlertsRemoteDataSource remote;

  List<StockAlertModel> _stockBajo = [];
  List<StockAlertModel> _ventasSinStock = [];
  List<StockAlertModel> _porReponer = [];
  bool _isLoading = false;
  String? _error;

  AlertsProvider({required this.remote});

  List<StockAlertModel> get stockBajo => _stockBajo;
  List<StockAlertModel> get ventasSinStock => _ventasSinStock;
  List<StockAlertModel> get porReponer => _porReponer;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalAlertas => _stockBajo.length + _ventasSinStock.length;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  /// Carga todas las alertas.
  Future<void> cargar() async {
    _setLoading(true);
    _error = null;
    try {
      _stockBajo = await remote.obtenerStockBajo();
      _ventasSinStock = await remote.obtenerVentasSinStock();
      _porReponer = await remote.obtenerProductosPorReponer();
    } catch (e) {
      _error = 'Error al cargar alertas: ${e.toString()}';
    } finally {
      _setLoading(false);
    }
  }
}

AlertsProvider crearAlertsProvider() {
  return AlertsProvider(
    remote: AlertsRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
}
