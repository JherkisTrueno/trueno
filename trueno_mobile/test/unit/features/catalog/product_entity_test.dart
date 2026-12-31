import 'package:flutter_test/flutter_test.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';

void main() {
  group('ProductEntity', () {
    ProductEntity crearProducto({
      int stock = 10,
      int stockMinimo = 5,
      int ventasSinStock = 0,
    }) {
      return ProductEntity(
        id: 1,
        codigo: 'FOC-20W',
        nombre: 'Foco LED 20W',
        precio1: 25.0,
        stock: stock,
        stockBodega: 3,
        stockMinimo: stockMinimo,
        ventasSinStock: ventasSinStock,
        ubicacion: 'tienda',
        activo: true,
        alternativaIds: [],
        fechaCreacion: DateTime(2026, 1, 1),
        fechaEdicion: DateTime(2026, 1, 1),
      );
    }

    test('stockBajo es true cuando stock <= stockMinimo', () {
      expect(crearProducto(stock: 5, stockMinimo: 5).stockBajo, true);
      expect(crearProducto(stock: 3, stockMinimo: 5).stockBajo, true);
      expect(crearProducto(stock: 10, stockMinimo: 5).stockBajo, false);
    });

    test('sinStock es true cuando stock == 0', () {
      expect(crearProducto(stock: 0).sinStock, true);
      expect(crearProducto(stock: 1).sinStock, false);
    });

    test('tieneVentasSinStock es true cuando ventasSinStock > 0', () {
      expect(crearProducto(ventasSinStock: 2).tieneVentasSinStock, true);
      expect(crearProducto(ventasSinStock: 0).tieneVentasSinStock, false);
    });

    test('toString contiene información clave', () {
      final p = crearProducto();
      expect(p.toString(), contains('FOC-20W'));
      expect(p.toString(), contains('Foco LED 20W'));
    });
  });
}
