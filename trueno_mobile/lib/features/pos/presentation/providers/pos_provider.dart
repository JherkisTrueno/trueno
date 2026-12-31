import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/pos/data/datasources/pos_remote_datasource.dart';
import 'package:trueno_mobile/features/pos/data/repositories/pos_repository_impl.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';
import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/abrir_venta_usecase.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/agregar_producto_venta_usecase.dart';

class PosProvider extends ChangeNotifier {
  final PosRepository repository;
  final AbrirVentaUseCase abrirVentaUseCase;
  final AgregarProductoVentaUseCase agregarProductoUseCase;

  List<CartItemEntity> _items = [];
  int? _ventaId;
  bool _isLoading = false;
  AppFailure? _error;
  double _total = 0;

  PosProvider({
    required this.repository,
    required this.abrirVentaUseCase,
    required this.agregarProductoUseCase,
  });

  List<CartItemEntity> get items => _items;
  int? get ventaId => _ventaId;
  bool get isLoading => _isLoading;
  AppFailure? get error => _error;
  double get total => _total;
  bool get tieneItems => _items.isNotEmpty;

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void _setError(AppFailure? e) { _error = e; notifyListeners(); }
  void _recalcularTotal() {
    _total = _items.fold(0, (sum, i) => sum + i.subtotal);
    notifyListeners();
  }

  Future<void> agregarProducto(ProductEntity producto, {int cantidad = 1, int precioNivel = 1}) async {
    final precio = _obtenerPrecio(producto, precioNivel);
    if (precio == null) {
      _setError(const ValidationFailure(message: 'Producto sin precio válido'));
      return;
    }

    // Si ya existe, incrementar cantidad
    final existente = _items.firstWhereOrNull(
      (i) => i.productoId == producto.id && i.precioNivel == precioNivel,
    );

    if (existente != null) {
      _items = _items.map((i) =>
        i.productoId == producto.id && i.precioNivel == precioNivel
            ? i.copyWith(cantidad: i.cantidad + cantidad)
            : i,
      ).toList();
    } else {
      _items.add(CartItemEntity(
        productoId: producto.id,
        nombre: producto.nombre,
        codigo: producto.codigo,
        cantidad: cantidad,
        precioUnitario: precio,
        precioNivel: precioNivel,
        precios: [
          producto.precio1,
          if (producto.precio2 != null) producto.precio2!,
          if (producto.precio3 != null) producto.precio3!,
          if (producto.precio4 != null) producto.precio4!,
        ].where((p) => p > 0).toList(),
        stock: producto.stock,
      ),);
    }

    _ventaId ??= await _abrirVentaSiEsNecesario();
    try {
      await agregarProductoUseCase(_ventaId!, CartItemEntity(
        productoId: producto.id,
        nombre: producto.nombre,
        codigo: producto.codigo,
        cantidad: cantidad,
        precioUnitario: precio,
        precioNivel: precioNivel,
        precios: [],
        stock: producto.stock,
      ),);
    } catch (_) {}

    _recalcularTotal();
  }

  double? _obtenerPrecio(ProductEntity p, int nivel) {
    switch (nivel) {
      case 1: return p.precio1;
      case 2: return p.precio2;
      case 3: return p.precio3;
      case 4: return p.precio4;
      default: return p.precio1;
    }
  }

  Future<int> _abrirVentaSiEsNecesario() async {
    if (_ventaId != null) return _ventaId!;
    try {
      final id = await abrirVentaUseCase();
      _ventaId = id;
      return id;
    } catch (_) {
      return 0;
    }
  }

  void quitarItem(int productoId, {int precioNivel = 1}) {
    _items.removeWhere((i) => i.productoId == productoId && i.precioNivel == precioNivel);
    _recalcularTotal();
  }

  void cambiarCantidad(int productoId, int nuevaCantidad, {int precioNivel = 1}) {
    if (nuevaCantidad < 1) {
      quitarItem(productoId, precioNivel: precioNivel);
      return;
    }
    _items = _items.map((i) =>
      i.productoId == productoId && i.precioNivel == precioNivel
          ? i.copyWith(cantidad: nuevaCantidad)
          : i,
    ).toList();
    _recalcularTotal();
  }

  void cambiarPrecio(int productoId, int nuevoNivel, ProductEntity producto) {
    _items = _items.map((i) {
      if (i.productoId == productoId) {
        final nuevoPrecio = _obtenerPrecio(producto, nuevoNivel) ?? i.precioUnitario;
        return i.copyWith(precioUnitario: nuevoPrecio, precioNivel: nuevoNivel);
      }
      return i;
    }).toList();
    _recalcularTotal();
  }

  void limpiarCarrito() {
    _items = [];
    _ventaId = null;
    _total = 0;
    _error = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> cerrarVenta(String metodoPago) async {
    if (_items.isEmpty || _ventaId == null) return null;
    _setLoading(true);
    _setError(null);
    try {
      final resultado = await repository.cerrarVenta(_ventaId!, metodoPago);
      limpiarCarrito();
      return resultado;
    } on AppFailure catch (e) {
      _setError(e);
      return null;
    } finally {
      _setLoading(false);
    }
  }
}

PosProvider crearPosProvider() {
  final repository = PosRepositoryImpl(
    remote: PosRemoteDataSourceImpl(GetIt.instance<Dio>()),
  );
  return PosProvider(
    repository: repository,
    abrirVentaUseCase: AbrirVentaUseCase(repository),
    agregarProductoUseCase: AgregarProductoVentaUseCase(repository),
  );
}

extension FirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
