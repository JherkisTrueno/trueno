import 'package:dio/dio.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/core/network/api_client.dart';
import 'package:trueno_mobile/features/inventory/domain/entities/inventory_movement_entity.dart';

abstract class InventoryRemoteDataSource {
  Future<Map<String, dynamic>> ingresarStock(int productoId, int cantidad, String motivo, String ubicacion);
  Future<Map<String, dynamic>> ajustarStock(int productoId, int nuevoStock, String ubicacion);
  Future<Map<String, dynamic>> moverBodegaATienda(int productoId, int cantidad);
  Future<List<InventoryMovementEntity>> obtenerHistorial(int productoId);
}

class InventoryRemoteDataSourceImpl implements InventoryRemoteDataSource {
  final Dio dio;
  InventoryRemoteDataSourceImpl(this.dio);

  @override
  Future<Map<String, dynamic>> ingresarStock(int productoId, int cantidad, String motivo, String ubicacion) async {
    final res = await dio.post('/productos/$productoId/ingresar-stock', queryParameters: {'cantidad': cantidad, 'motivo': motivo, 'ubicacion': ubicacion});
    return Map<String, dynamic>.from(res.data);
  }

  @override
  Future<Map<String, dynamic>> ajustarStock(int productoId, int nuevoStock, String ubicacion) async {
    final res = await dio.post('/productos/$productoId/ajustar-stock', queryParameters: {'nuevo_stock': nuevoStock, 'ubicacion': ubicacion});
    return Map<String, dynamic>.from(res.data);
  }

  @override
  Future<Map<String, dynamic>> moverBodegaATienda(int productoId, int cantidad) async {
    final res = await dio.post('/productos/$productoId/mover-bodega-tienda', queryParameters: {'cantidad': cantidad});
    return Map<String, dynamic>.from(res.data);
  }

  @override
  Future<List<InventoryMovementEntity>> obtenerHistorial(int productoId) async {
    final res = await dio.get('/productos/$productoId/historial');
    final List<dynamic> data = res.data['movimientos'] ?? [];
    return data.map((j) => InventoryMovementEntity(
      id: j['id'], productoId: j['producto_id'], nombreProducto: j['nombre_producto'],
      codigoProducto: j['codigo_producto'], tipo: j['tipo'], motivo: j['motivo'],
      cantidad: j['cantidad'], referenciaId: j['referencia_id']?.toString(),
      usuarioNombre: j['usuario_nombre'], fecha: DateTime.parse(j['fecha']),
    )).toList();
  }
}
