import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/pos/domain/entities/cart_item_entity.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

/// Pantalla de Punto de Venta.
/// Búsqueda tolerante a acentos + escáner + carrito con stepper/edición rápida + cobro.
class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final _busquedaController = TextEditingController();
  String _query = '';
  List<ProductEntity> _resultados = [];
  bool _buscando = false;

  PosProvider get _pos => context.read<PosProvider>();
  ProductProvider get _cat => context.read<ProductProvider>();

  @override
  void initState() {
    super.initState();
    _buscarProductos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _buscarProductos() async {
    if (!mounted) return;
    setState(() => _buscando = true);
    try {
      await _cat.cargarProductos(buscar: _query.isEmpty ? null : _query);
      if (!mounted) return;
      setState(() => _resultados = List.of(_cat.productos));
    } catch (_) {}
    if (mounted) setState(() => _buscando = false);
  }

  void _onQueryChanged(String v) {
    setState(() => _query = v);
    _buscarProductos();
  }

  Future<void> _escanearYAgregar() async {
    final codigo = await EscanerCodigoBarrasModal.abrir(context);
    if (codigo == null || codigo.isEmpty) return;

    final producto = await _cat.buscarPorCodigo(codigo);
    if (producto != null && mounted) {
      await _agregarAlCarrito(producto);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró producto con código: $codigo'),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Future<void> _agregarAlCarrito(ProductEntity p) async {
    await _pos.agregarProducto(p);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Agregado: ${p.nombre}'),
          duration: const Duration(milliseconds: 900),
        ),
      );
    }
  }

  Future<void> _editarCantidadDialog(CartItemEntity item) async {
    final ctrl = TextEditingController(text: '${item.cantidad}');
    final nueva = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: Text(item.nombre, style: const TextStyle(fontSize: 16, color: AppTheme.chrome)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Cantidad'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v.trim())),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text.trim())),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    if (nueva != null && mounted) {
      _pos.cambiarCantidad(item.productoId, nueva, precioNivel: item.precioNivel);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Punto de Venta'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: _escanearYAgregar,
            tooltip: 'Escanear código de barras',
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de búsqueda
          Container(
            color: AppTheme.surfaceElevated,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _busquedaController,
              decoration: InputDecoration(
                hintText: 'Nombre, código interno o barras...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_query.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _busquedaController.clear();
                          _onQueryChanged('');
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
                      onPressed: _escanearYAgregar,
                    ),
                  ],
                ),
                filled: true,
                fillColor: AppTheme.surfaceDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: _onQueryChanged,
            ),
          ),

          // Resultados de búsqueda
          Expanded(
            child: _buscando
                ? const Center(child: CircularProgressIndicator())
                : _resultados.isEmpty
                    ? const Center(
                        child: Text(
                          'Sin resultados. Prueba sin acentos o escanea un código.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _resultados.length,
                        itemBuilder: (_, i) {
                          final p = _resultados[i];
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: p.imagenUrl != null && p.imagenUrl!.isNotEmpty
                                  ? Image.network(
                                      p.imagenUrl!,
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.inventory_2, size: 36),
                                    )
                                  : const SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(Icons.inventory_2, color: AppTheme.textMuted),
                                    ),
                            ),
                            title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${p.codigo}${p.stockBodega > 0 ? ' · Bod: ${p.stockBodega}' : ''} · Bs ${p.precio1.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (p.stock == 0 ? AppTheme.danger : AppTheme.success)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                p.stock == 0 ? 'Sin stock' : '${p.stock} uds',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: p.stock == 0 ? AppTheme.danger : AppTheme.success,
                                ),
                              ),
                            ),
                            onTap: () => _agregarAlCarrito(p),
                          );
                        },
                      ),
          ),

          // Carrito inferior con contador -, editable, + y quitar
          Consumer<PosProvider>(
            builder: (_, pos, __) {
              if (pos.items.isEmpty) return const SizedBox.shrink();
              return Container(
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  border: Border(top: BorderSide(color: AppTheme.borderStrong)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 190),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: pos.items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: AppTheme.borderSubtle),
                        itemBuilder: (_, i) {
                          final item = pos.items[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.nombre,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Bs ${item.precioUnitario.toStringAsFixed(2)} c/u · Sub: Bs ${item.subtotal.toStringAsFixed(2)}',
                                        style: const TextStyle(fontSize: 11, color: AppTheme.brandAccent),
                                      ),
                                    ],
                                  ),
                                ),
                                // Stepper compacto: -  [número editable]  +
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceContainer,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppTheme.borderSubtle),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () => pos.cambiarCantidad(
                                          item.productoId,
                                          item.cantidad - 1,
                                          precioNivel: item.precioNivel,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          child: Icon(Icons.remove, size: 16, color: AppTheme.textPrimary),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => _editarCantidadDialog(item),
                                        child: Container(
                                          constraints: const BoxConstraints(minWidth: 30),
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                          child: Text(
                                            '${item.cantidad}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.chrome,
                                            ),
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => pos.cambiarCantidad(
                                          item.productoId,
                                          item.cantidad + 1,
                                          precioNivel: item.precioNivel,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          child: Icon(Icons.add, size: 16, color: AppTheme.brandPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppTheme.danger, size: 19),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Quitar producto',
                                  onPressed: () => pos.quitarItem(
                                    item.productoId,
                                    precioNivel: item.precioNivel,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(color: AppTheme.borderSubtle),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total (${pos.cantidadTotal} uds)',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Bs ${pos.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.brandPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: pos.total > 0 ? () => context.push(AppRoutes.posPago) : null,
                            icon: const Icon(Icons.payment),
                            label: const Text('Cobrar'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => pos.limpiarCarrito(),
                          icon: const Icon(Icons.delete_sweep),
                          label: const Text('Limpiar'),
                          style: OutlinedButton.styleFrom(foregroundColor: AppTheme.danger),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
