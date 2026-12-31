import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';

abstract class PosRepository {
  Future<int> abrirVenta();
  Future<void> agregarProducto(int ventaId, CartItemEntity item);
  Future<void> eliminarProducto(int ventaId, int productoId);
  Future<Map<String, dynamic>> cerrarVenta(int ventaId, String metodoPago);
  Future<Map<String, dynamic>> obtenerVenta(int ventaId);
}
