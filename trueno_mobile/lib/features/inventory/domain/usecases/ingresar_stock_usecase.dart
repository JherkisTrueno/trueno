import 'package:trueno_mobile/features/inventory/domain/entities/inventory_movement_entity.dart';
import 'package:trueno_mobile/features/inventory/domain/repositories/inventory_repository.dart';

class IngresarStockUseCase {
  final InventoryRepository repository;
  IngresarStockUseCase(this.repository);
  Future<Map<String, dynamic>> call(int productoId, int cantidad, String motivo, String ubicacion) =>
      repository.ingresarStock(productoId, cantidad, motivo, ubicacion);
}

class AjustarStockUseCase {
  final InventoryRepository repository;
  AjustarStockUseCase(this.repository);
  Future<Map<String, dynamic>> call(int productoId, int nuevoStock, String ubicacion) =>
      repository.ajustarStock(productoId, nuevoStock, ubicacion);
}

class MoverBodegaATiendaUseCase {
  final InventoryRepository repository;
  MoverBodegaATiendaUseCase(this.repository);
  Future<Map<String, dynamic>> call(int productoId, int cantidad) =>
      repository.moverBodegaATienda(productoId, cantidad);
}

class ObtenerHistorialUseCase {
  final InventoryRepository repository;
  ObtenerHistorialUseCase(this.repository);
  Future<List<InventoryMovementEntity>> call(int productoId) async {
    return await repository.obtenerHistorial(productoId);
  }
}
