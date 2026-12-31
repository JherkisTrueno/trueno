import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/inventory/data/datasources/inventory_remote_datasource.dart';
import 'package:trueno_mobile/features/inventory/domain/entities/inventory_movement_entity.dart';
import 'package:trueno_mobile/features/inventory/domain/repositories/inventory_repository.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  final InventoryRemoteDataSource remote;
  InventoryRepositoryImpl({required this.remote});

  @override
  Future<Map<String, dynamic>> ingresarStock(int productoId, int cantidad, String motivo, String ubicacion) async {
    try { return await remote.ingresarStock(productoId, cantidad, motivo, ubicacion); } on AppFailure { rethrow; }
  }

  @override
  Future<Map<String, dynamic>> ajustarStock(int productoId, int nuevoStock, String ubicacion) async {
    try { return await remote.ajustarStock(productoId, nuevoStock, ubicacion); } on AppFailure { rethrow; }
  }

  @override
  Future<Map<String, dynamic>> moverBodegaATienda(int productoId, int cantidad) async {
    try { return await remote.moverBodegaATienda(productoId, cantidad); } on AppFailure { rethrow; }
  }

  @override
  Future<List<InventoryMovementEntity>> obtenerHistorial(int productoId) async {
    try { return await remote.obtenerHistorial(productoId); } on AppFailure { rethrow; }
  }
}
