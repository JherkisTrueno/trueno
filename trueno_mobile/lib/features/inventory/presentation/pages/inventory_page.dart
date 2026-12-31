import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/utils/text_utils.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  ProductEntity? _productoSeleccionado;
  final _busquedaController = TextEditingController();
  final _cantidadController = TextEditingController(text: '1');
  String _motivo = 'compra';
  String _ubicacion = 'tienda';
  List<ProductEntity> _sugerencias = [];
  bool _mostrarSugerencias = false;

  InventoryProvider get _inv => context.read<InventoryProvider>();
  ProductProvider get _cat => context.read<ProductProvider>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        // En Bodega->Tienda, si el producto seleccionado tiene 0 en bodega, se limpia.
        if (_tabController.index == 2 &&
            _productoSeleccionado != null &&
            _productoSeleccionado!.stockBodega <= 0) {
          _productoSeleccionado = null;
          _busquedaController.clear();
        }
        _sugerencias = [];
        _mostrarSugerencias = false;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cat.cargarProductos();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _busquedaController.dispose();
    _cantidadController.dispose();
    super.dispose();
  }

  void _filtrarSugerencias(String query) {
    final soloConBodega = _tabController.index == 2;
    final base = soloConBodega
        ? _cat.productos.where((p) => p.stockBodega > 0)
        : _cat.productos;
    final q = query.trim();
    if (q.isEmpty && !soloConBodega) {
      setState(() {
        _sugerencias = [];
        _mostrarSugerencias = false;
      });
      return;
    }
    final matches = base
        .where(
          (p) =>
              q.isEmpty ||
              coincideSinAcentos(
                '${p.nombre} ${p.codigo} ${p.codigoBarras ?? ''} ${p.categoria ?? ''}',
                q,
              ),
        )
        .take(20)
        .toList();
    setState(() {
      _sugerencias = matches;
      _mostrarSugerencias = true;
    });
  }

  void _seleccionarProducto(ProductEntity p) {
    FocusScope.of(context).unfocus();
    setState(() {
      _productoSeleccionado = p;
      _busquedaController.text = '${p.nombre} (${p.codigo})';
      _sugerencias = [];
      _mostrarSugerencias = false;
      if (_tabController.index == 1) {
        _cantidadController.text =
            '${_ubicacion == 'tienda' ? p.stock : p.stockBodega}';
      } else {
        _cantidadController.text = '1';
      }
    });
  }

  Future<void> _escanearProducto() async {
    final codigo = await EscanerCodigoBarrasModal.abrir(context);
    if (codigo == null || codigo.isEmpty || !mounted) return;

    final norm = codigo.trim().toLowerCase();
    ProductEntity? encontrado;
    for (final p in _cat.productos) {
      if (p.codigo.toLowerCase() == norm ||
          (p.codigoBarras ?? '').toLowerCase() == norm) {
        encontrado = p;
        break;
      }
    }

    encontrado ??= await _cat.buscarPorCodigo(codigo.trim());

    if (!mounted) return;
    if (encontrado != null) {
      if (_tabController.index == 2 && encontrado.stockBodega <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${encontrado.nombre} no tiene stock en bodega (0 uds)'),
            backgroundColor: AppTheme.warning,
          ),
        );
        return;
      }
      _seleccionarProducto(encontrado);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Seleccionado: ${encontrado.nombre}'),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró producto con código: $codigo'),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Future<void> _refrescarSeleccionado() async {
    final sel = _productoSeleccionado;
    if (sel == null) return;
    await _cat.cargarProductos();
    if (!mounted) return;
    for (final p in _cat.productos) {
      if (p.id == sel.id) {
        setState(() => _productoSeleccionado = p);
        break;
      }
    }
  }

  void _mostrarResultado(bool ok, String msgOk, String msgErr) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? msgOk : msgErr),
        backgroundColor: ok ? AppTheme.success : AppTheme.danger,
      ),
    );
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
            onPressed: () async {
              await _cat.cargarProductos();
              await _refrescarSeleccionado();
            },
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
        foregroundColor: const Color(0xFF061508),
        icon: const Icon(Icons.add_box),
        label: const Text('Nuevo Producto'),
      ),
    );
  }

  Widget _buildIngresar() => _buildForm(
        campos: [
          _campoCantidad(),
          _campoMotivo(),
          _campoUbicacion(),
        ],
        accion: 'Ingresar Stock',
        onAccion: () async {
          final p = _productoSeleccionado;
          if (p == null) return;
          final cant = int.tryParse(_cantidadController.text.trim()) ?? 0;
          if (cant <= 0) {
            _mostrarResultado(false, '', 'Ingresa una cantidad mayor a 0');
            return;
          }
          final ok = await _inv.ingresarStock(p.id, cant, _motivo, _ubicacion);
          _mostrarResultado(
            ok,
            'Stock ingresado (+$cant)',
            _inv.error?.message ?? 'Error al ingresar stock',
          );
          if (ok) {
            _cantidadController.text = '1';
            await _refrescarSeleccionado();
          }
        },
      );

  Widget _buildAjustar() => _buildForm(
        campos: [
          _campoUbicacion(
            onChange: (val) {
              final p = _productoSeleccionado;
              if (p != null) {
                _cantidadController.text =
                    '${val == 'tienda' ? p.stock : p.stockBodega}';
              }
            },
          ),
          _campoCantidad(label: 'Nuevo stock real'),
        ],
        accion: 'Guardar Ajuste',
        onAccion: () async {
          final p = _productoSeleccionado;
          if (p == null) return;
          final nuevo = int.tryParse(_cantidadController.text.trim());
          if (nuevo == null || nuevo < 0) {
            _mostrarResultado(false, '', 'El stock debe ser 0 o mayor');
            return;
          }
          final ok = await _inv.ajustarStock(p.id, nuevo, _ubicacion);
          _mostrarResultado(
            ok,
            'Stock ajustado a $nuevo uds',
            _inv.error?.message ?? 'Error al ajustar stock',
          );
          if (ok) await _refrescarSeleccionado();
        },
      );

  Widget _buildMover() => _buildForm(
        campos: [
          _campoCantidad(label: 'Cantidad a mover a tienda'),
        ],
        accion: 'Mover a Tienda',
        onAccion: () async {
          final p = _productoSeleccionado;
          if (p == null) return;
          final cant = int.tryParse(_cantidadController.text.trim()) ?? 0;
          if (cant <= 0) {
            _mostrarResultado(false, '', 'Ingresa una cantidad mayor a 0');
            return;
          }
          final ok = await _inv.moverBodegaATienda(p.id, cant);
          _mostrarResultado(
            ok,
            'Se movieron $cant uds a tienda',
            _inv.error?.message ?? 'Error al mover de bodega a tienda',
          );
          if (ok) {
            _cantidadController.text = '1';
            await _refrescarSeleccionado();
          }
        },
      );

  Widget _buildForm({
    required List<Widget> campos,
    required String accion,
    required VoidCallback onAccion,
  }) {
    final sel = _productoSeleccionado;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Buscador con menú desplegable por coincidencia (tolerante a acentos)
          TextField(
            controller: _busquedaController,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Buscar producto',
              hintText: 'Nombre, código interno o barras...',
              prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busquedaController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() {
                          _busquedaController.clear();
                          _productoSeleccionado = null;
                          _sugerencias = [];
                          _mostrarSugerencias = false;
                        });
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
                    tooltip: 'Escanear código de barras',
                    onPressed: _escanearProducto,
                  ),
                ],
              ),
            ),
            onTap: () {
              if (_tabController.index == 2 && _busquedaController.text.isEmpty) {
                _filtrarSugerencias('');
              }
            },
            onChanged: _filtrarSugerencias,
          ),

          if (_mostrarSugerencias) ...[
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderStrong),
              ),
              child: _sugerencias.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Sin coincidencias',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _sugerencias.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AppTheme.borderSubtle),
                      itemBuilder: (_, i) {
                        final p = _sugerencias[i];
                        return ListTile(
                          dense: true,
                          title: Text(
                            p.nombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${p.codigo}${p.codigoBarras != null ? ' · ${p.codigoBarras}' : ''}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                          trailing: Text(
                            'T:${p.stock}  B:${p.stockBodega}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandAccent,
                            ),
                          ),
                          onTap: () => _seleccionarProducto(p),
                        );
                      },
                    ),
            ),
          ],

          // Tarjeta del producto seleccionado
          if (sel != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.brandPrimary.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sel.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.chrome,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cód: ${sel.codigo}${sel.codigoBarras != null ? '  ·  Barras: ${sel.codigoBarras}' : ''}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _stockChip('Tienda: ${sel.stock}', AppTheme.brandAccent),
                      const SizedBox(width: 8),
                      _stockChip('Bodega: ${sel.stockBodega}', AppTheme.info),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          for (var i = 0; i < campos.length; i++) ...[
            campos[i],
            if (i < campos.length - 1) const SizedBox(height: 16),
          ],

          const SizedBox(height: 26),

          Consumer<InventoryProvider>(
            builder: (_, inv, __) => SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: sel != null && !inv.isLoading ? onAccion : null,
                icon: inv.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF061508),
                        ),
                      )
                    : const Icon(Icons.check_circle),
                label: Text(accion),
              ),
            ),
          ),

          if (sel == null) ...[
            const SizedBox(height: 10),
            const Text(
              'Busca o escanea un producto para continuar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stockChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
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

  Widget _campoUbicacion({ValueChanged<String>? onChange}) {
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
      onChanged: (v) {
        final next = v ?? 'tienda';
        setState(() => _ubicacion = next);
        onChange?.call(next);
      },
    );
  }
}
