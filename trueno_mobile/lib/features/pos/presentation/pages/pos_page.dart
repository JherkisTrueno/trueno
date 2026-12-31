import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

/// Pantalla de Punto de Venta.
/// Búsqueda de productos + escáner + carrito inferior + cobro.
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
    setState(() { _buscando = true; });
    try {
      await _cat.cargarProductos(buscar: _query.isEmpty ? null : _query);
      setState(() { _resultados = List.of(_cat.productos); });
    } catch (_) {}
    setState(() { _buscando = false; });
  }

  void _onQueryChanged(String v) {
    setState(() { _query = v; });
    _buscarProductos();
  }

  /// Escanea un código de barras (modal) y agrega el producto al carrito.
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
        SnackBar(content: Text('Agregado: ${p.nombre}'), duration: const Duration(seconds: 1)),
      );
    }
    setState(() { _query = ''; _resultados = []; });
    _busquedaController.clear();
    _buscarProductos();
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
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Nombre o código del producto...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
                  onPressed: _escanearYAgregar,
                ),
                filled: true,
                fillColor: AppTheme.surfaceDark,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              onChanged: _onQueryChanged,
            ),
          ),

          // Resultados de búsqueda
          Expanded(
            child: _buscando
                ? const Center(child: CircularProgressIndicator())
                : _resultados.isEmpty
                    ? const Center(child: Text('Escribe para buscar o escanea un código', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: _resultados.length,
                        itemBuilder: (_, i) {
                          final p = _resultados[i];
                          return ListTile(
                            leading: p.imagenUrl != null && p.imagenUrl!.isNotEmpty
                                ? Image.network(p.imagenUrl!, width: 44, height: 44, fit: BoxFit.cover)
                                : const Icon(Icons.inventory, size: 44),
                            title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('${p.codigo} · Bs ${p.precio1.toStringAsFixed(2)}'),
                            trailing: Text(
                              '${p.stock} uds',
                              style: TextStyle(color: p.stock == 0 ? Colors.red : Colors.green),
                            ),
                            onTap: p.stock == 0 ? null : () => _agregarAlCarrito(p),
                          );
                        },
                      ),
          ),

          // Carrito inferior (solo si hay items)
          Consumer<PosProvider>(
            builder: (_, pos, __) {
              if (pos.items.isEmpty) return const SizedBox.shrink();
              return Container(
                color: AppTheme.surfaceElevated,
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Lista de items del carrito
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: pos.items.length,
                        itemBuilder: (_, i) {
                          final item = pos.items[i];
                          return ListTile(
                            dense: true,
                            title: Text(item.nombre, style: const TextStyle(fontSize: 13)),
                            subtitle: Text('${item.cantidad} x Bs ${item.precioUnitario.toStringAsFixed(2)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Bs ${item.subtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.brandPrimary),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle, color: Colors.red, size: 18),
                                  onPressed: () => pos.quitarItem(item.productoId, precioNivel: item.precioNivel),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total (${pos.items.length} items)', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('Bs ${pos.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.brandPrimary)),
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
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.brandPrimary, foregroundColor: Colors.black),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => pos.limpiarCarrito(),
                          icon: const Icon(Icons.delete),
                          label: const Text('Limpiar'),
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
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
