/// Ítem del carrito de ventas (estado local de la app).
class CartItemEntity {
  final int productoId;
  final String nombre;
  final String codigo;
  final int cantidad;
  final double precioUnitario;
  final int precioNivel;
  final List<double> precios;
  final int? stock;

  CartItemEntity({
    required this.productoId,
    required this.nombre,
    required this.codigo,
    required this.cantidad,
    required this.precioUnitario,
    required this.precioNivel,
    required this.precios,
    this.stock,
  });

  double get subtotal => cantidad * precioUnitario;

  CartItemEntity copyWith({
    int? productoId,
    String? nombre,
    String? codigo,
    int? cantidad,
    double? precioUnitario,
    int? precioNivel,
    List<double>? precios,
    int? stock,
  }) {
    return CartItemEntity(
      productoId: productoId ?? this.productoId,
      nombre: nombre ?? this.nombre,
      codigo: codigo ?? this.codigo,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      precioNivel: precioNivel ?? this.precioNivel,
      precios: precios ?? this.precios,
      stock: stock ?? this.stock,
    );
  }

  @override
  String toString() {
    return 'CartItem($nombre x$cantidad @ Bs $precioUnitario)';
  }
}
