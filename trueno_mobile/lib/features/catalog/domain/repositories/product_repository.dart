import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';

/// Contrato del repositorio de productos.
abstract class ProductRepository {
  /// Lista productos con filtros opcionales.
  Future<List<ProductEntity>> listarProductos({
    int skip = 0,
    int limit = 100,
    String? buscar,
    bool soloActivos = true,
    String? categoria,
    bool soloConImagen = false,
  });

  /// Obtiene categorías disponibles.
  Future<List<String>> listarCategorias({bool soloActivos = true});

  /// Busca un producto por su código (útil para escáner de código de barras).
  Future<ProductEntity?> obtenerProductoPorCodigo(String codigo);

  /// Obtiene un producto por su ID.
  Future<ProductEntity?> obtenerProducto(int productoId);

  /// Crea un nuevo producto.
  Future<ProductEntity> crearProducto({
    required String codigo,
    String? codigoBarras,
    required String nombre,
    String? descripcion,
    String? categoria,
    String? imagenUrl,
    required double precio1,
    double? precio2,
    double? precio3,
    double? precio4,
    int stockInicial = 0,
    int stockBodegaInicial = 0,
    int stockMinimo = 5,
    String ubicacion = 'tienda',
    List<int>? alternativaIds,
  });

  /// Actualiza un producto existente.
  Future<ProductEntity> actualizarProducto({
    required int id,
    String? codigo,
    String? codigoBarras,
    String? nombre,
    String? descripcion,
    String? categoria,
    String? imagenUrl,
    double? precio1,
    double? precio2,
    double? precio3,
    double? precio4,
    int? stockMinimo,
    int? stockBodega,
    String? ubicacion,
    List<int>? alternativaIds,
  });

  /// Marca un producto como descontinuado (soft delete).
  Future<void> descontinuarProducto(int productoId);

  /// Reactiva un producto descontinuado.
  Future<void> reactivarProducto(int productoId);

  /// Obtiene productos alternativos/compatibles.
  Future<List<ProductEntity>> obtenerAlternativas(int productoId);

  /// Obtiene historial de movimientos de inventario de un producto.
  Future<List<Map<String, dynamic>>> obtenerHistorial(int productoId);
}
