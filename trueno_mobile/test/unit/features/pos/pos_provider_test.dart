import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';
import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/abrir_venta_usecase.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/agregar_producto_venta_usecase.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';

class MockPosRepository extends Mock implements PosRepository {}

void main() {
  group('PosProvider', () {
    late MockPosRepository mockRepository;
    late PosProvider provider;

    setUpAll(() {
      registerFallbackValue(CartItemEntity(
        productoId: 0,
        nombre: '',
        codigo: '',
        cantidad: 1,
        precioUnitario: 0,
        precioNivel: 1,
        precios: [],
      ),);
    });

    setUp(() {
      mockRepository = MockPosRepository();
      provider = PosProvider(
        repository: mockRepository,
        abrirVentaUseCase: AbrirVentaUseCase(mockRepository),
        agregarProductoUseCase: AgregarProductoVentaUseCase(mockRepository),
      );
      when(() => mockRepository.abrirVenta()).thenAnswer((_) async => 100);
      when(() => mockRepository.agregarProducto(any(), any())).thenAnswer((_) async {});
      when(() => mockRepository.cerrarVenta(any(), any())).thenAnswer((_) async => {
            'venta': {'id': 100, 'total': 50.0},
            'recibo': {'codigo_qr': 'ABC123'},
          },);
    });

    ProductEntity crearProducto({int stock = 10}) {
      return ProductEntity(
        id: 1,
        codigo: 'FOC-20W',
        nombre: 'Foco LED 20W',
        precio1: 25.0,
        stock: stock,
        stockBodega: 0,
        stockMinimo: 5,
        ventasSinStock: 0,
        ubicacion: 'tienda',
        activo: true,
        alternativaIds: [],
        fechaCreacion: DateTime(2026),
        fechaEdicion: DateTime(2026),
      );
    }

    test('estado inicial: carrito vacío y sin venta', () {
      expect(provider.items, isEmpty);
      expect(provider.ventaId, isNull);
      expect(provider.total, 0.0);
      expect(provider.tieneItems, false);
    });

    test('agregarProducto agrega item al carrito local sin abrir venta hasta cobrar', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);

      expect(provider.ventaId, isNull);
      expect(provider.items.length, 1);
      expect(provider.items.first.productoId, 1);
      expect(provider.items.first.cantidad, 1);
      expect(provider.total, 25.0);
      verifyNever(() => mockRepository.abrirVenta());
    });

    test('agregarProducto dos veces el mismo producto incrementa cantidad', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);
      await provider.agregarProducto(producto);

      expect(provider.items.length, 1);
      expect(provider.items.first.cantidad, 2);
      expect(provider.total, 50.0);
    });

    test('quitarItem elimina el item del carrito', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);
      provider.quitarItem(1);

      expect(provider.items, isEmpty);
      expect(provider.total, 0.0);
    });

    test('cambiarCantidad actualiza la cantidad', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);
      provider.cambiarCantidad(1, 5);

      expect(provider.items.first.cantidad, 5);
      expect(provider.total, 125.0);
    });

    test('cambiarCantidad a 0 elimina el item', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);
      provider.cambiarCantidad(1, 0);

      expect(provider.items, isEmpty);
    });

    test('limpiarCarrito vacía el carrito y resetea ventaId', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);
      provider.limpiarCarrito();

      expect(provider.items, isEmpty);
      expect(provider.ventaId, isNull);
      expect(provider.total, 0.0);
    });

    test('cerrVenta abre venta, sincroniza items y limpia el carrito', () async {
      final producto = crearProducto();
      await provider.agregarProducto(producto);

      final resultado = await provider.cerrarVenta('efectivo');

      expect(resultado, isNotNull);
      expect(resultado!['venta']['id'], 100);
      expect(provider.items, isEmpty);
      verify(() => mockRepository.abrirVenta()).called(1);
      verify(() => mockRepository.agregarProducto(100, any())).called(1);
      verify(() => mockRepository.cerrarVenta(100, 'efectivo')).called(1);
    });

    test('cerrVenta con carrito vacío retorna null', () async {
      final resultado = await provider.cerrarVenta('efectivo');
      expect(resultado, isNull);
      verifyNever(() => mockRepository.cerrarVenta(any(), any()));
    });
  });
}
