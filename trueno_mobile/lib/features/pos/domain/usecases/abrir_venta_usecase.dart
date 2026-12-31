import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';

class AbrirVentaUseCase {
  final PosRepository repository;
  AbrirVentaUseCase(this.repository);
  Future<int> call() => repository.abrirVenta();
}
