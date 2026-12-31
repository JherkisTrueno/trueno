import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _productoId = 0;
  final _cantidadController = TextEditingController(text: '1');
  String _motivo = 'compra';
  String _ubicacion = 'tienda';

  InventoryProvider get _inv => context.read<InventoryProvider>();
  ProductProvider get _cat => context.read<ProductProvider>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cantidadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Inventario'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'Actualizar',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.brandPrimary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.brandPrimary,
          tabs: const [
            Tab(text: 'Ingresar'),
            Tab(text: 'Ajustar'),
            Tab(text: 'Bodega→Tienda'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildIngresar(),
          _buildAjustar(),
          _buildMover(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.productCreate),
        backgroundColor: AppTheme.brandPrimary,
        foregroundColor: const Color(0xFF052E16),
        icon: const Icon(Icons.add_box),
        label: const Text('Nuevo Producto'),
      ),
    );
  }

  Widget _buildIngresar() => _buildForm(
    title: 'Ingresar Stock',
    hintProducto: 'Buscar producto...',
    onProductoSeleccionado: (id) => _productoId = id,
    campos: [
      _campoCantidad(),
      _campoMotivo(),
      _campoUbicacion(),
    ],
    accion: 'Ingresar',
    onAccion: () async {
      final ok = await _inv.ingresarStock(_productoId, int.tryParse(_cantidadController.text) ?? 1, _motivo, _ubicacion);
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock ingresado')));
        _cantidadController.text = '1';
      }
    },
  );

  Widget _buildAjustar() => _buildForm(
    title: 'Ajustar Stock',
    hintProducto: 'Buscar producto...',
    onProductoSeleccionado: (id) => _productoId = id,
    campos: [
      _campoCantidad(label: 'Nuevo stock real'),
      _campoUbicacion(),
    ],
    accion: 'Ajustar',
    onAccion: () async {
      final ok = await _inv.ajustarStock(_productoId, int.tryParse(_cantidadController.text) ?? 0, _ubicacion);
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock ajustado')));
        _cantidadController.text = '1';
      }
    },
  );

  Widget _buildMover() => _buildForm(
    title: 'Mover Bodega → Tienda',
    hintProducto: 'Buscar producto...',
    onProductoSeleccionado: (id) => _productoId = id,
    campos: [
      _campoCantidad(),
    ],
    accion: 'Mover',
    onAccion: () async {
      final ok = await _inv.moverBodegaATienda(_productoId, int.tryParse(_cantidadController.text) ?? 1);
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock movido')));
        _cantidadController.text = '1';
      }
    },
  );

  /// Abre el modal de escaneo y selecciona el producto por su código.
  Future<void> _escanearProducto(
    ValueChanged<int> onProductoSeleccionado,
  ) async {
    final codigo = await EscanerCodigoBarrasModal.abrir(context);
    if (codigo == null || !mounted) return;

    // Si el producto ya está en la lista cargada, seleccionarlo directamente
    final p = _cat.productos.firstWhereOrNull((x) => x.codigo == codigo);
    if (p != null) {
      onProductoSeleccionado(p.id);
      return;
    }

    // Si no está en la lista, buscarlo por código en el backend
    final producto = await _cat.buscarPorCodigo(codigo);
    if (producto != null && mounted) {
      onProductoSeleccionado(producto.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Producto seleccionado: ${producto.nombre}'),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró producto con código: $codigo'),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Widget _buildForm({
    required String title,
    required String hintProducto,
    required ValueChanged<int> onProductoSeleccionado,
    required List<Widget> campos,
    required String accion,
    required VoidCallback onAccion,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Campo de búsqueda/escaneo de producto
          TextField(
            decoration: InputDecoration(
              hintText: hintProducto,
              prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
              suffixIcon: IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
                tooltip: 'Escanear código de barras',
                onPressed: () => _escanearProducto(onProductoSeleccionado),
              ),
            ),
            onSubmitted: (v) {
              final p = _cat.productos.firstWhereOrNull((x) => x.codigo == v);
              if (p != null) onProductoSeleccionado(p.id);
            },
          ),
          const SizedBox(height: 24),

          // Campos del formulario con espaciado generoso
          for (var i = 0; i < campos.length; i++) ...[
            campos[i],
            if (i < campos.length - 1) const SizedBox(height: 20),
          ],

          const SizedBox(height: 32),

          // Botón de acción
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _productoId > 0 ? onAccion : null,
              icon: const Icon(Icons.check_circle),
              label: Text(accion),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.brandPrimary,
                foregroundColor: const Color(0xFF052E16),
              ),
            ),
          ),
          if (_productoId == 0) ...[
            const SizedBox(height: 12),
            const Text(
              'Busca o escanea un producto primero',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _campoCantidad({String label = 'Cantidad'}) {
    return TextField(
      controller: _cantidadController,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.numbers, color: AppTheme.brandPrimary),
      ),
    );
  }

  Widget _campoMotivo() {
    return DropdownButtonFormField<String>(
      initialValue: _motivo,
      dropdownColor: AppTheme.surfaceContainer,
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: const InputDecoration(
        labelText: 'Motivo',
        prefixIcon: Icon(Icons.info_outline, color: AppTheme.brandPrimary),
      ),
      items: const [
        DropdownMenuItem(value: 'compra', child: Text('Compra')),
        DropdownMenuItem(value: 'devolucion', child: Text('Devolución')),
        DropdownMenuItem(value: 'correccion', child: Text('Corrección')),
      ],
      onChanged: (v) => setState(() => _motivo = v ?? 'compra'),
    );
  }

  Widget _campoUbicacion() {
    return DropdownButtonFormField<String>(
      initialValue: _ubicacion,
      dropdownColor: AppTheme.surfaceContainer,
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: const InputDecoration(
        labelText: 'Ubicación',
        prefixIcon: Icon(Icons.place_outlined, color: AppTheme.brandPrimary),
      ),
      items: const [
        DropdownMenuItem(value: 'tienda', child: Text('Tienda')),
        DropdownMenuItem(value: 'bodega', child: Text('Bodega')),
      ],
      onChanged: (v) => setState(() => _ubicacion = v ?? 'tienda'),
    );
  }
}

extension FirstWhereOrNull<T> on List<ProductEntity> {
  ProductEntity? firstWhereOrNull(bool Function(ProductEntity) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
