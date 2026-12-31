import 'package:flutter_test/flutter_test.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';

void main() {
  group('CartItemEntity', () {
    CartItemEntity crearItem({
      int cantidad = 2,
      double precioUnitario = 25.0,
    }) {
      return CartItemEntity(
        productoId: 1,
        nombre: 'Foco LED 20W',
        codigo: 'FOC-20W',
        cantidad: cantidad,
        precioUnitario: precioUnitario,
        precioNivel: 1,
        precios: [25.0, 23.0],
        stock: 10,
      );
    }

    test('subtotal calcula cantidad * precioUnitario', () {
      expect(crearItem(cantidad: 2, precioUnitario: 25.0).subtotal, 50.0);
      expect(crearItem(cantidad: 3, precioUnitario: 10.5).subtotal, 31.5);
    });

    test('copyWith cambia cantidad y mantiene otros campos', () {
      final original = crearItem();
      final copiado = original.copyWith(cantidad: 5);
      expect(copiado.cantidad, 5);
      expect(copiado.nombre, original.nombre);
      expect(copiado.precioUnitario, original.precioUnitario);
      expect(copiado.productoId, original.productoId);
    });

    test('copyWith cambia precioUnitario', () {
      final original = crearItem();
      final copiado = original.copyWith(precioUnitario: 30.0, precioNivel: 2);
      expect(copiado.precioUnitario, 30.0);
      expect(copiado.precioNivel, 2);
    });

    test('toString contiene nombre y cantidad', () {
      final item = crearItem();
      expect(item.toString(), contains('Foco LED 20W'));
      expect(item.toString(), contains('x2'));
    });
  });
}
