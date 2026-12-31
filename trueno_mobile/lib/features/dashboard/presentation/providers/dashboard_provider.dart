import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/features/dashboard/data/datasources/dashboard_remote_datasource.dart';
import 'package:trueno_mobile/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:trueno_mobile/features/dashboard/domain/entities/dashboard_entity.dart';
import 'package:trueno_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';

/// Proveedor de estado del dashboard.
class DashboardProvider extends ChangeNotifier {
  final DashboardRepository repository;

  DashboardEntity _datos = DashboardEntity.vacio();
  CashShiftEntity? _estadoCaja;
  bool _isLoading = false;
  String? _error;

  DashboardProvider({required this.repository});

  DashboardEntity get datos => _datos;
  CashShiftEntity? get estadoCaja => _estadoCaja;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get cajaAbierta => _estadoCaja != null;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  /// Carga los KPIs del dashboard y el estado de la caja.
  Future<void> cargar() async {
    _setLoading(true);
    _error = null;
    try {
      _datos = await repository.obtenerDashboard();
      _estadoCaja = await repository.obtenerEstadoCaja();
    } catch (e) {
      _error = 'Error al cargar datos: ${e.toString()}';
    } finally {
      _setLoading(false);
    }
  }
}

DashboardProvider crearDashboardProvider() {
  final repository = DashboardRepositoryImpl(
    remote: DashboardRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
  return DashboardProvider(repository: repository);
}
