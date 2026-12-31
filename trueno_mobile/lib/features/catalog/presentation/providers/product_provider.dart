import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/catalog/data/repositories/product_repository_impl.dart';
import 'package:trueno_mobile/features/catalog/data/datasources/product_remote_datasource.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/listar_productos_usecase.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/obtener_producto_por_codigo_usecase.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/listar_categorias_usecase.dart';

/// Proveedor de estado para el catálogo de productos.
class ProductProvider extends ChangeNotifier {
  final ProductRepository repository;
  final ListarProductosUseCase listarProductosUseCase;
  final ObtenerProductoPorCodigoUseCase obtenerProductoPorCodigoUseCase;
  final ListarCategoriasUseCase listarCategoriasUseCase;

  List<ProductEntity> _productos = [];
  List<String> _categorias = [];
  ProductEntity? _productoSeleccionado;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  AppFailure? _error;
  int _skip = 0;
  bool _hasMore = true;

  ProductProvider({
    required this.repository,
    required this.listarProductosUseCase,
    required this.obtenerProductoPorCodigoUseCase,
    required this.listarCategoriasUseCase,
  });

  List<ProductEntity> get productos => _productos;
  List<String> get categorias => _categorias;
  ProductEntity? get productoSeleccionado => _productoSeleccionado;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  AppFailure? get error => _error;
  bool get hasMore => _hasMore;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(AppFailure? error) {
    _error = error;
    notifyListeners();
  }

  /// Carga productos con filtros (pull-to-refresh o primera carga).
  Future<void> cargarProductos({
    String? buscar,
    String? categoria,
    bool soloActivos = true,
    bool soloConImagen = false,
  }) async {
    _skip = 0;
    _hasMore = true;
    _productos = [];
    _setLoading(true);
    _setError(null);

    try {
      final productos = await listarProductosUseCase(
        limit: 50,
        buscar: buscar,
        soloActivos: soloActivos,
        categoria: categoria,
        soloConImagen: soloConImagen,
      );
      _productos = productos;
      _skip = productos.length;
      _hasMore = productos.length >= 50;
    } on AppFailure catch (e) {
      _setError(e);
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al cargar productos'));
    } finally {
      _setLoading(false);
    }
  }

  /// Carga más productos (scroll infinito).
  Future<void> cargarMasProductos({
    String? buscar,
    String? categoria,
    bool soloActivos = true,
  }) async {
    if (_isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final productos = await listarProductosUseCase(
        skip: _skip,
        limit: 50,
        buscar: buscar,
        soloActivos: soloActivos,
        categoria: categoria,
      );
      _productos.addAll(productos);
      _skip += productos.length;
      _hasMore = productos.length >= 50;
    } on AppFailure catch (e) {
      _setError(e);
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al cargar más productos'));
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Busca productos por texto (con debounce manejado en la UI).
  Future<void> buscarProductos(String query, {String? categoria}) async {
    await cargarProductos(
      buscar: query.isEmpty ? null : query,
      categoria: categoria,
    );
  }

  /// Filtra por categoría.
  Future<void> filtrarPorCategoria(String? categoria) async {
    await cargarProductos(categoria: categoria);
  }

  /// Carga categorías disponibles.
  Future<void> cargarCategorias() async {
    try {
      _categorias = await listarCategoriasUseCase();
      notifyListeners();
    } on AppFailure catch (e) {
      _setError(e);
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al cargar categorías'));
    }
  }

  /// Busca un producto por su código (escáner de código de barras).
  Future<ProductEntity?> buscarPorCodigo(String codigo) async {
    _setLoading(true);
    _setError(null);
    try {
      final producto = await obtenerProductoPorCodigoUseCase(codigo);
      _productoSeleccionado = producto;
      notifyListeners();
      return producto;
    } on AppFailure catch (e) {
      _setError(e);
      return null;
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al buscar producto'));
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Selecciona un producto para ver su detalle.
  void seleccionarProducto(ProductEntity? producto) {
    _productoSeleccionado = producto;
    notifyListeners();
  }

  /// Carga un producto por su ID (para la pantalla de detalle).
  /// Si ya está seleccionado y coincide, no vuelve a pedirlo.
  Future<void> cargarProductoPorId(int productoId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _productoSeleccionado?.id == productoId) return;
    _setLoading(true);
    try {
      final producto = await repository.obtenerProducto(productoId);
      _productoSeleccionado = producto;
      notifyListeners();
    } on AppFailure catch (e) {
      _setError(e);
    } catch (_) {
      _setError(const ServerFailure(message: 'Error al cargar el producto'));
    } finally {
      _setLoading(false);
    }
  }

  /// Limpia errores.
  void limpiarError() {
    _error = null;
    notifyListeners();
  }

  /// Crea un nuevo producto. Retorna el producto creado o null si falló.
  Future<ProductEntity?> crearProducto({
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
    _setLoading(true);
    _setError(null);
    try {
      final producto = await repository.crearProducto(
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
      // Recargar la lista para incluir el nuevo producto
      await cargarProductos(soloActivos: false);
      return producto;
    } on AppFailure catch (e) {
      _setError(e);
      return null;
    } catch (_) {
      _setError(const ServerFailure(message: 'Error inesperado al crear producto'));
      return null;
    } finally {
      _setLoading(false);
    }
  }
}

/// Inyección automática del provider (llamado desde service_locator si se desea).
ProductProvider crearProductProvider() {
  final repository = ProductRepositoryImpl(
    remoteDataSource: ProductRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
  return ProductProvider(
    repository: repository,
    listarProductosUseCase: ListarProductosUseCase(repository),
    obtenerProductoPorCodigoUseCase: ObtenerProductoPorCodigoUseCase(repository),
    listarCategoriasUseCase: ListarCategoriasUseCase(repository),
  );
}
