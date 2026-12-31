/// Entidad de dominio que representa un producto del catálogo.
class ProductEntity {
  final int id;
  final String codigo;
  final String? codigoBarras;
  final String nombre;
  final String? descripcion;
  final String? categoria;
  final String? imagenUrl;
  final double precio1;
  final double? precio2;
  final double? precio3;
  final double? precio4;
  final int stock;
  final int stockBodega;
  final int stockMinimo;
  final int ventasSinStock;
  final String ubicacion;
  final bool activo;
  final List<int> alternativaIds;
  final DateTime fechaCreacion;
  final DateTime fechaEdicion;

  const ProductEntity({
    required this.id,
    required this.codigo,
    this.codigoBarras,
    required this.nombre,
    this.descripcion,
    this.categoria,
    this.imagenUrl,
    required this.precio1,
    this.precio2,
    this.precio3,
    this.precio4,
    required this.stock,
    required this.stockBodega,
    required this.stockMinimo,
    required this.ventasSinStock,
    required this.ubicacion,
    required this.activo,
    required this.alternativaIds,
    required this.fechaCreacion,
    required this.fechaEdicion,
  });

  /// Indica si el producto tiene stock bajo (≤ stockMinimo)
  bool get stockBajo => stock <= stockMinimo;

  /// Indica si el producto está sin stock
  bool get sinStock => stock == 0;

  /// Indica si tiene ventas sin stock pendientes
  bool get tieneVentasSinStock => ventasSinStock > 0;

  @override
  String toString() {
    return 'Producto(id: $id, codigo: $codigo, codigoBarras: $codigoBarras, nombre: $nombre)';
  }
}
