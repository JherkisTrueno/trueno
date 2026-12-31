import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/catalog/data/datasources/product_remote_datasource.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';

/// Implementación del repositorio de productos.
class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource remoteDataSource;

  ProductRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ProductEntity>> listarProductos({
    int skip = 0,
    int limit = 100,
    String? buscar,
    bool soloActivos = true,
    String? categoria,
    bool soloConImagen = false,
  }) async {
    try {
      return await remoteDataSource.listarProductos(
        skip: skip,
        limit: limit,
        buscar: buscar,
        soloActivos: soloActivos,
        categoria: categoria,
        soloConImagen: soloConImagen,
      );
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al listar productos');
    }
  }

  @override
  Future<List<String>> listarCategorias({bool soloActivos = true}) async {
    try {
      return await remoteDataSource.listarCategorias(soloActivos: soloActivos);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al listar categorías');
    }
  }

  @override
  Future<ProductEntity?> obtenerProductoPorCodigo(String codigo) async {
    try {
      return await remoteDataSource.obtenerProductoPorCodigo(codigo);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al buscar producto por código');
    }
  }

  @override
  Future<ProductEntity?> obtenerProducto(int productoId) async {
    try {
      return await remoteDataSource.obtenerProducto(productoId);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al obtener producto');
    }
  }

  @override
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
  }) async {
    try {
      return await remoteDataSource.crearProducto(
        codigo: codigo,
        codigoBarras: codigoBarras,
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
        imagenUrl: imagenUrl,
        precio1: precio1,
        precio2: precio2,
        precio3: precio3,
        precio4: precio4,
        stockInicial: stockInicial,
        stockBodegaInicial: stockBodegaInicial,
        stockMinimo: stockMinimo,
        ubicacion: ubicacion,
        alternativaIds: alternativaIds,
      );
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al crear producto');
    }
  }

  @override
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
  }) async {
    try {
      return await remoteDataSource.actualizarProducto(
        id: id,
        codigo: codigo,
        codigoBarras: codigoBarras,
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
        imagenUrl: imagenUrl,
        precio1: precio1,
        precio2: precio2,
        precio3: precio3,
        precio4: precio4,
        stockMinimo: stockMinimo,
        stockBodega: stockBodega,
        ubicacion: ubicacion,
        alternativaIds: alternativaIds,
      );
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al actualizar producto');
    }
  }

  @override
  Future<void> descontinuarProducto(int productoId) async {
    try {
      await remoteDataSource.descontinuarProducto(productoId);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al descontinuar producto');
    }
  }

  @override
  Future<void> reactivarProducto(int productoId) async {
    try {
      await remoteDataSource.reactivarProducto(productoId);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al reactivar producto');
    }
  }

  @override
  Future<List<ProductEntity>> obtenerAlternativas(int productoId) async {
    try {
      return await remoteDataSource.obtenerAlternativas(productoId);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al obtener alternativas');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerHistorial(int productoId) async {
    try {
      // Endpoint de historial aún no implementado en el datasource remoto
      // Se conectará cuando se implemente la fase H-07 (historial de movimientos)
      return [];
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const ServerFailure(message: 'Error inesperado al obtener historial');
    }
  }
}
