import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';

/// Caso de uso: listar categorías disponibles.
class ListarCategoriasUseCase {
  final ProductRepository repository;

  ListarCategoriasUseCase(this.repository);

  Future<List<String>> call({bool soloActivos = true}) async {
    return await repository.listarCategorias(soloActivos: soloActivos);
  }
}
