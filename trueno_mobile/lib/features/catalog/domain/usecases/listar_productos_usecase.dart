import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';

/// Caso de uso: listar productos con filtros.
class ListarProductosUseCase {
  final ProductRepository repository;

  ListarProductosUseCase(this.repository);

  Future<List<ProductEntity>> call({
    int skip = 0,
    int limit = 100,
    String? buscar,
    bool soloActivos = true,
    String? categoria,
    bool soloConImagen = false,
  }) async {
    return await repository.listarProductos(
      skip: skip,
      limit: limit,
      buscar: buscar,
      soloActivos: soloActivos,
      categoria: categoria,
      soloConImagen: soloConImagen,
    );
  }
}
