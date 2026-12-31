import 'package:trueno_mobile/core/errors/app_failure.dart';
import 'package:trueno_mobile/features/pos/data/datasources/pos_remote_datasource.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';
import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';

class PosRepositoryImpl implements PosRepository {
  final PosRemoteDataSource remote;
  PosRepositoryImpl({required this.remote});

  int? _ventaIdActiva;

  @override
  Future<int> abrirVenta() async {
    try {
      final id = await remote.abrirVenta();
      _ventaIdActiva = id;
      return id;
    } on AppFailure {
      rethrow;
    }
  }

  int? get ventaIdActiva => _ventaIdActiva;

  @override
  Future<void> agregarProducto(int ventaId, CartItemEntity item) async {
    try {
      await remote.agregarProducto(ventaId, item);
    } on AppFailure {
      rethrow;
    }
  }

  @override
  Future<void> eliminarProducto(int ventaId, int productoId) async {
    try {
      await remote.eliminarProducto(ventaId, productoId);
    } on AppFailure {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> cerrarVenta(int ventaId, String metodoPago) async {
    try {
      return await remote.cerrarVenta(ventaId, metodoPago);
    } on AppFailure {
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> obtenerVenta(int ventaId) async {
    try {
      return {};
    } on AppFailure {
      rethrow;
    }
  }
}
