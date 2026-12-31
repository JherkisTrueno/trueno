import 'package:dio/dio.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/catalog/data/models/product_model.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';

/// Datasource remoto de productos (API FastAPI).
abstract class ProductRemoteDataSource {
  Future<List<ProductEntity>> listarProductos({
    int skip = 0,
    int limit = 100,
    String? buscar,
    bool soloActivos = true,
    String? categoria,
    bool soloConImagen = false,
  });

  Future<List<String>> listarCategorias({bool soloActivos = true});

  Future<ProductEntity?> obtenerProductoPorCodigo(String codigo);

  Future<ProductEntity?> obtenerProducto(int productoId);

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

  Future<void> descontinuarProducto(int productoId);
  Future<void> reactivarProducto(int productoId);
  Future<List<ProductEntity>> obtenerAlternativas(int productoId);
}

/// Implementación del datasource remoto usando Dio.
class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  final Dio dio;

  ProductRemoteDataSourceImpl(this.dio);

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
      final response = await dio.get('/productos/', queryParameters: {
        'skip': skip,
        'limit': limit,
        if (buscar != null && buscar.isNotEmpty) 'buscar': buscar,
        'solo_activos': soloActivos,
        if (categoria != null && categoria.isNotEmpty) 'categoria': categoria,
        'solo_con_imagen': soloConImagen,
      },);
      final data = response.data as List<dynamic>;
      return data.map((json) => ProductModel.fromJson(json as Map<String, dynamic>).toEntity()).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<String>> listarCategorias({bool soloActivos = true}) async {
    try {
      final response = await dio.get('/productos/categorias',
          queryParameters: {'solo_activos': soloActivos},);
      final data = response.data as List<dynamic>;
      return data.cast<String>();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ProductEntity?> obtenerProductoPorCodigo(String codigo) async {
    try {
      final response = await dio.get('/productos/codigo/$codigo');
      return ProductModel.fromJson(response.data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _mapError(e);
    }
  }

  @override
  Future<ProductEntity?> obtenerProducto(int productoId) async {
    try {
      final response = await dio.get('/productos/$productoId');
      return ProductModel.fromJson(response.data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _mapError(e);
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
      final response = await dio.post('/productos/', data: {
        'codigo': codigo,
        if (codigoBarras != null && codigoBarras.isNotEmpty) 'codigo_barras': codigoBarras,
        'nombre': nombre,
        'descripcion': descripcion,
        'categoria': categoria,
        'imagen_url': imagenUrl,
        'precio1': precio1,
        'precio2': precio2,
        'precio3': precio3,
        'precio4': precio4,
        'stock_inicial': stockInicial,
        'stock_bodega_inicial': stockBodegaInicial,
        'stock_minimo': stockMinimo,
        'ubicacion': ubicacion,
        'alternativa_ids': alternativaIds,
      },);
      return ProductModel.fromJson(response.data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      throw _mapError(e);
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
      final response = await dio.put('/productos/$id', data: {
        if (codigo != null) 'codigo': codigo,
        if (codigoBarras != null) 'codigo_barras': codigoBarras,
        if (nombre != null) 'nombre': nombre,
        if (descripcion != null) 'descripcion': descripcion,
        if (categoria != null) 'categoria': categoria,
        if (imagenUrl != null) 'imagen_url': imagenUrl,
        if (precio1 != null) 'precio1': precio1,
        if (precio2 != null) 'precio2': precio2,
        if (precio3 != null) 'precio3': precio3,
        if (precio4 != null) 'precio4': precio4,
        if (stockMinimo != null) 'stock_minimo': stockMinimo,
        if (stockBodega != null) 'stock_bodega': stockBodega,
        if (ubicacion != null) 'ubicacion': ubicacion,
        if (alternativaIds != null) 'alternativa_ids': alternativaIds,
      },);
      return ProductModel.fromJson(response.data['producto'] as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> descontinuarProducto(int productoId) async {
    try {
      await dio.delete('/productos/$productoId');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> reactivarProducto(int productoId) async {
    try {
      await dio.post('/productos/$productoId/reactivar');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<ProductEntity>> obtenerAlternativas(int productoId) async {
    try {
      final response = await dio.get('/productos/$productoId/alternativas');
      final data = response.data as List<dynamic>;
      return data.map((json) => ProductModel.fromJson(json as Map<String, dynamic>).toEntity()).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  AppFailure _mapError(DioException e) {
    switch (e.response?.statusCode) {
      case 401:
        return AuthFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'No autorizado.',
          statusCode: e.response?.statusCode,
        );
      case 403:
        return AuthFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'No autorizado.',
          statusCode: e.response?.statusCode,
        );
      case 404:
        return NotFoundFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Producto no encontrado.',
          statusCode: e.response?.statusCode,
        );
      case 400:
        return ValidationFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Error de validación.',
          statusCode: e.response?.statusCode,
        );
      default:
        return ServerFailure(
          message: (e.response?.data as Map?)?['detail']?.toString() ??
              'Error del servidor.',
          statusCode: e.response?.statusCode,
        );
    }
  }
}
