import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';

/// Caso de uso: obtener producto por código (escáner).
class ObtenerProductoPorCodigoUseCase {
  final ProductRepository repository;

  ObtenerProductoPorCodigoUseCase(this.repository);

  Future<ProductEntity?> call(String codigo) async {
    return await repository.obtenerProductoPorCodigo(codigo);
  }
}
