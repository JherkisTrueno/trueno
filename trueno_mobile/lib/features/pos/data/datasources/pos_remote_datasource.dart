import 'package:dio/dio.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/core/network/api_client.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';

abstract class PosRemoteDataSource {
  Future<int> abrirVenta();
  Future<void> agregarProducto(int ventaId, CartItemEntity item);
  Future<void> eliminarProducto(int ventaId, int productoId);
  Future<Map<String, dynamic>> cerrarVenta(int ventaId, String metodoPago);
}

class PosRemoteDataSourceImpl implements PosRemoteDataSource {
  final Dio dio;
  PosRemoteDataSourceImpl(this.dio);

  @override
  Future<int> abrirVenta() async {
    final response = await dio.post('/ventas/abrir');
    return response.data['venta_id'] as int;
  }

  @override
  Future<void> agregarProducto(int ventaId, CartItemEntity item) async {
    await dio.post('/ventas/$ventaId/productos', data: {
      'producto_id': item.productoId,
      'cantidad': item.cantidad,
      'precio_unitario': item.precioUnitario,
    });
  }

  @override
  Future<void> eliminarProducto(int ventaId, int productoId) async {
    await dio.delete('/ventas/$ventaId/productos/$productoId');
  }

  @override
  Future<Map<String, dynamic>> cerrarVenta(int ventaId, String metodoPago) async {
    final response = await dio.post(
      '/ventas/$ventaId/cerrar',
      data: {'metodo_pago': metodoPago},
    );
    return Map<String, dynamic>.from(response.data);
  }
}
