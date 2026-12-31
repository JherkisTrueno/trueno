import 'package:dio/dio.dart';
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
    return Map<String, dynamic>.from(res.data as Map);
  }

  @override
  Future<Map<String, dynamic>> ajustarStock(int productoId, int nuevoStock, String ubicacion) async {
    final res = await dio.post('/productos/$productoId/ajustar-stock', queryParameters: {'nuevo_stock': nuevoStock, 'ubicacion': ubicacion});
    return Map<String, dynamic>.from(res.data as Map);
  }

  @override
  Future<Map<String, dynamic>> moverBodegaATienda(int productoId, int cantidad) async {
    final res = await dio.post('/productos/$productoId/mover-bodega-tienda', queryParameters: {'cantidad': cantidad});
    return Map<String, dynamic>.from(res.data as Map);
  }

  @override
  Future<List<InventoryMovementEntity>> obtenerHistorial(int productoId) async {
    final res = await dio.get('/productos/$productoId/historial');
    final responseData = res.data as Map<String, dynamic>;
    final producto = responseData['producto'] as Map<String, dynamic>? ?? {};
    final data = (responseData['movimientos'] ?? []) as List<dynamic>;
    final prodId = (producto['id'] as num?)?.toInt() ?? productoId;
    final prodNombre = producto['nombre'] as String? ?? '';
    final prodCodigo = producto['codigo'] as String? ?? '';
    return data.map((j) {
      final json = j as Map<String, dynamic>;
      return InventoryMovementEntity(
        id: json['id'] as int,
        productoId: (json['producto_id'] as num?)?.toInt() ?? prodId,
        nombreProducto: json['nombre_producto'] as String? ?? prodNombre,
        codigoProducto: json['codigo_producto'] as String? ?? prodCodigo,
        tipo: json['tipo'] as String,
        motivo: json['motivo'] as String,
        cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
        referenciaId: json['referencia_id']?.toString(),
        usuarioNombre: json['usuario_nombre'] as String?,
        fecha: DateTime.parse(json['fecha'] as String),
      );
    }).toList();
  }
}
