import 'package:trueno_mobile/features/inventory/domain/entities/inventory_movement_entity.dart';

abstract class InventoryRepository {
  Future<Map<String, dynamic>> ingresarStock(int productoId, int cantidad, String motivo, String ubicacion);
  Future<Map<String, dynamic>> ajustarStock(int productoId, int nuevoStock, String ubicacion);
  Future<Map<String, dynamic>> moverBodegaATienda(int productoId, int cantidad);
  Future<List<InventoryMovementEntity>> obtenerHistorial(int productoId);
}
