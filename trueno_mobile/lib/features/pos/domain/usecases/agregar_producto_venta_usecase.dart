import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';
import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';

class AgregarProductoVentaUseCase {
  final PosRepository repository;
  AgregarProductoVentaUseCase(this.repository);
  Future<void> call(int ventaId, CartItemEntity item) =>
      repository.agregarProducto(ventaId, item);
}
