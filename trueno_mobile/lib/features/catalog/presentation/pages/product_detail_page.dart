import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:provider/provider.dart';

/// Pantalla de detalle de un producto.
class ProductDetailPage extends StatefulWidget {
  final int productoId;

  const ProductDetailPage({super.key, required this.productoId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  @override
  void initState() {
    super.initState();
    // Siempre refresca el producto al abrir el detalle para mostrar stock actualizado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().cargarProductoPorId(
        widget.productoId,
        forceRefresh: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final productoId = widget.productoId;
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Detalle del Producto'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.products),
          tooltip: 'Volver',
        ),
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, child) {
          final producto = provider.productoSeleccionado;

          if (producto == null || producto.id != productoId) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Imagen del producto
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: producto.imagenUrl != null &&
                            producto.imagenUrl!.isNotEmpty
                        ? Image.network(
                            producto.imagenUrl!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildImagePlaceholder(),
                          )
                        : _buildImagePlaceholder(),
                  ),
                ),
                const SizedBox(height: 20),

                // Códigos (interno + barras)
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.label, size: 18, color: AppTheme.brandPrimary),
                        const SizedBox(width: 6),
                        Text(
                          'Código interno: ${producto.codigo}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    if (producto.codigoBarras != null && producto.codigoBarras!.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.qr_code, size: 18, color: AppTheme.info),
                          const SizedBox(width: 6),
                          Text(
                            'Barras: ${producto.codigoBarras}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.info,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Nombre
                Text(
                  producto.nombre,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),

                // Descripción
                if (producto.descripcion != null &&
                    producto.descripcion!.isNotEmpty) ...[
                  Text(
                    producto.descripcion!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[400],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Categoría
                Row(
                  children: [
                    const Icon(Icons.category,
                        size: 18, color: AppTheme.brandPrimary,),
                    const SizedBox(width: 8),
                    Text(
                      producto.categoria ?? 'General',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Stock
                _buildInfoRow(
                  icon: Icons.inventory,
                  label: 'Stock Tienda',
                  value: '${producto.stock} uds',
                  color: _getStockColor(producto),
                ),
                _buildInfoRow(
                  icon: Icons.warehouse,
                  label: 'Stock Bodega',
                  value: '${producto.stockBodega} uds',
                  color: AppTheme.brandPrimary,
                ),
                _buildInfoRow(
                  icon: Icons.warning,
                  label: 'Stock Mínimo',
                  value: '${producto.stockMinimo} uds',
                  color: Colors.orange,
                ),
                const SizedBox(height: 20),

                // Precios
                const Text(
                  'Precios',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                _buildPrecioRow('Precio 1', producto.precio1, true),
                if (producto.precio2 != null)
                  _buildPrecioRow('Precio 2', producto.precio2!, false),
                if (producto.precio3 != null)
                  _buildPrecioRow('Precio 3', producto.precio3!, false),
                if (producto.precio4 != null)
                  _buildPrecioRow('Precio 4', producto.precio4!, false),
                const SizedBox(height: 20),

                // Estado y ubicación
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6,),
                      decoration: BoxDecoration(
                        color: producto.activo
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.grey.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            producto.activo
                                ? Icons.check_circle
                                : Icons.block,
                            size: 16,
                            color: producto.activo
                                ? Colors.green
                                : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            producto.activo ? 'Activo' : 'Descontinuado',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: producto.activo
                                  ? Colors.green
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6,),
                      decoration: BoxDecoration(
                        color: AppTheme.brandPrimary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on, size: 16, color: AppTheme.brandPrimary),
                          const SizedBox(width: 6),
                          Text(
                            producto.ubicacion.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.brandPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Alternativas
                if (producto.alternativaIds.isNotEmpty) ...[
                  const Text(
                    'Alternativas Compatibles',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${producto.alternativaIds.length} producto(s) sugerido(s) como alternativa',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Acciones reales de stock
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _mostrarDialogoIngreso(producto),
                        icon: const Icon(Icons.add_box_outlined),
                        label: const Text('Ingresar Stock'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandPrimary,
                          foregroundColor: const Color(0xFF061508),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _mostrarDialogoAjuste(producto),
                        icon: const Icon(Icons.tune),
                        label: const Text('Ajustar'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.warning,
                          side: const BorderSide(color: AppTheme.warning),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (producto.stockBodega > 0)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _mostrarDialogoMoverBodega(producto),
                      icon: const Icon(Icons.swap_horiz),
                      label: Text('Mover Bodega → Tienda (${producto.stockBodega} disp.)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.info,
                        side: const BorderSide(color: AppTheme.info),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                // Fechas
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fechas',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Creado: ${_formatearFecha(producto.fechaCreacion)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[400],
                        ),
                      ),
                      Text(
                        'Editado: ${_formatearFecha(producto.fechaEdicion)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrecioRow(String label, double precio, bool esPrincipal) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[400],
              fontWeight: esPrincipal ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          Text(
            'Bs ${precio.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: esPrincipal
                  ? AppTheme.brandPrimary
                  : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _recargarProducto(int id) async {
    await context.read<ProductProvider>().cargarProductoPorId(id, forceRefresh: true);
    if (!mounted) return;
    await context.read<ProductProvider>().cargarProductos(soloActivos: false);
  }

  Future<void> _mostrarDialogoIngreso(ProductEntity producto) async {
    final cantCtrl = TextEditingController(text: '1');
    String motivo = 'compra';
    String ubicacion = 'tienda';

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          title: const Text('Ingresar Stock', style: TextStyle(color: AppTheme.chrome)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cantCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cantidad'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: motivo,
                dropdownColor: AppTheme.surfaceContainer,
                decoration: const InputDecoration(labelText: 'Motivo'),
                items: const [
                  DropdownMenuItem(value: 'compra', child: Text('Compra')),
                  DropdownMenuItem(value: 'devolucion', child: Text('Devolución')),
                  DropdownMenuItem(value: 'correccion', child: Text('Corrección')),
                ],
                onChanged: (v) => setDlg(() => motivo = v ?? 'compra'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: ubicacion,
                dropdownColor: AppTheme.surfaceContainer,
                decoration: const InputDecoration(labelText: 'Ubicación'),
                items: const [
                  DropdownMenuItem(value: 'tienda', child: Text('Tienda')),
                  DropdownMenuItem(value: 'bodega', child: Text('Bodega')),
                ],
                onChanged: (v) => setDlg(() => ubicacion = v ?? 'tienda'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ingresar')),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;
    final cantidad = int.tryParse(cantCtrl.text.trim()) ?? 0;
    if (cantidad <= 0) return;

    final inv = context.read<InventoryProvider>();
    final ok = await inv.ingresarStock(producto.id, cantidad, motivo, ubicacion);
    if (!mounted) return;
    if (ok) {
      await _recargarProducto(producto.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock ingresado correctamente'), backgroundColor: AppTheme.success),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(inv.error?.message ?? 'Error al ingresar stock'), backgroundColor: AppTheme.danger),
      );
    }
  }

  Future<void> _mostrarDialogoAjuste(ProductEntity producto) async {
    String ubicacion = 'tienda';
    final stockCtrl = TextEditingController(text: '${producto.stock}');

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          title: const Text('Ajustar Stock', style: TextStyle(color: AppTheme.chrome)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: ubicacion,
                dropdownColor: AppTheme.surfaceContainer,
                decoration: const InputDecoration(labelText: 'Ubicación'),
                items: const [
                  DropdownMenuItem(value: 'tienda', child: Text('Tienda')),
                  DropdownMenuItem(value: 'bodega', child: Text('Bodega')),
                ],
                onChanged: (v) {
                  setDlg(() {
                    ubicacion = v ?? 'tienda';
                    stockCtrl.text = '${ubicacion == 'tienda' ? producto.stock : producto.stockBodega}';
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nuevo stock real'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ajustar')),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;
    final nuevoStock = int.tryParse(stockCtrl.text.trim());
    if (nuevoStock == null || nuevoStock < 0) return;

    final inv = context.read<InventoryProvider>();
    final ok = await inv.ajustarStock(producto.id, nuevoStock, ubicacion);
    if (!mounted) return;
    if (ok) {
      await _recargarProducto(producto.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock ajustado correctamente'), backgroundColor: AppTheme.success),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(inv.error?.message ?? 'Error al ajustar stock'), backgroundColor: AppTheme.danger),
      );
    }
  }

  Future<void> _mostrarDialogoMoverBodega(ProductEntity producto) async {
    final cantCtrl = TextEditingController(text: '1');
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text('Mover Bodega → Tienda', style: TextStyle(color: AppTheme.chrome)),
        content: TextField(
          controller: cantCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Cantidad (máx. ${producto.stockBodega})',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Mover')),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;
    final cantidad = int.tryParse(cantCtrl.text.trim()) ?? 0;
    if (cantidad <= 0) return;

    final inv = context.read<InventoryProvider>();
    final ok = await inv.moverBodegaATienda(producto.id, cantidad);
    if (!mounted) return;
    if (ok) {
      await _recargarProducto(producto.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock movido a tienda'), backgroundColor: AppTheme.success),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(inv.error?.message ?? 'Error al mover stock'), backgroundColor: AppTheme.danger),
      );
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      color: AppTheme.surfaceDark,
      child: const Icon(
        Icons.image_not_supported,
        size: 60,
        color: Colors.grey,
      ),
    );
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year} ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }

  Color _getStockColor(ProductEntity producto) {
    if (producto.sinStock) return Colors.red;
    if (producto.stockBajo) return Colors.orange;
    return Colors.green;
  }
}
