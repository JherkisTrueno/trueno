import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/inventory/data/datasources/inventory_remote_datasource.dart';
import 'package:trueno_mobile/features/inventory/data/repositories/inventory_repository_impl.dart';
import 'package:trueno_mobile/features/inventory/domain/entities/inventory_movement_entity.dart';
import 'package:trueno_mobile/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:trueno_mobile/features/inventory/domain/usecases/ingresar_stock_usecase.dart';

class InventoryProvider extends ChangeNotifier {
  final InventoryRepository repository;
  final IngresarStockUseCase ingresarStockUseCase;
  final AjustarStockUseCase ajustarStockUseCase;
  final MoverBodegaATiendaUseCase moverBodegaATiendaUseCase;
  final ObtenerHistorialUseCase obtenerHistorialUseCase;

  bool _isLoading = false;
  AppFailure? _error;
  List<InventoryMovementEntity> _historial = [];

  InventoryProvider({
    required this.repository,
    required this.ingresarStockUseCase,
    required this.ajustarStockUseCase,
    required this.moverBodegaATiendaUseCase,
    required this.obtenerHistorialUseCase,
  });

  bool get isLoading => _isLoading;
  AppFailure? get error => _error;
  List<InventoryMovementEntity> get historial => _historial;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void _setError(AppFailure? e) { _error = e; notifyListeners(); }

  Future<bool> ingresarStock(int productoId, int cantidad, String motivo, String ubicacion) async {
    _setLoading(true); _setError(null);
    try {
      await ingresarStockUseCase(productoId, cantidad, motivo, ubicacion);
      return true;
    } on AppFailure catch (e) { _setError(e); return false; } finally { _setLoading(false); }
  }

  Future<bool> ajustarStock(int productoId, int nuevoStock, String ubicacion) async {
    _setLoading(true); _setError(null);
    try {
      await ajustarStockUseCase(productoId, nuevoStock, ubicacion);
      return true;
    } on AppFailure catch (e) { _setError(e); return false; } finally { _setLoading(false); }
  }

  Future<bool> moverBodegaATienda(int productoId, int cantidad) async {
    _setLoading(true); _setError(null);
    try {
      await moverBodegaATiendaUseCase(productoId, cantidad);
      return true;
    } on AppFailure catch (e) { _setError(e); return false; } finally { _setLoading(false); }
  }

  Future<void> cargarHistorial(int productoId) async {
    _setLoading(true);
    try {
      _historial = await obtenerHistorialUseCase(productoId);
    } catch (_) {}
    _setLoading(false);
  }
}

InventoryProvider crearInventoryProvider() {
  final repository = InventoryRepositoryImpl(
    remote: InventoryRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
  return InventoryProvider(
    repository: repository,
    ingresarStockUseCase: IngresarStockUseCase(repository),
    ajustarStockUseCase: AjustarStockUseCase(repository),
    moverBodegaATiendaUseCase: MoverBodegaATiendaUseCase(repository),
    obtenerHistorialUseCase: ObtenerHistorialUseCase(repository),
  );
}
