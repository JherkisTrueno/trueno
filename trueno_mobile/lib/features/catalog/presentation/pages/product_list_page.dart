import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/widgets/fondo_ambiental.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/catalog/presentation/widgets/product_card.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

/// Pantalla de listado de productos con búsqueda tolerante a acentos,
/// filtros reactivos, escaneo con doble verificación y vista por categorías desplegables / A–Z.
class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final _searchController = TextEditingController();
  String? _categoriaSeleccionada;
  bool _soloActivos = true;
  bool _soloConImagen = false;
  bool _mostrarFiltros = false;
  bool _agruparPorCategoria = true;
  Timer? _busquedaDebounce;

  ProductProvider get _productProvider => context.read<ProductProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargarDatos();
    });
  }

  @override
  void dispose() {
    _busquedaDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {});
    _busquedaDebounce?.cancel();
    _busquedaDebounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      _buscar,
    );
  }

  /// Escáner modal con doble verificación (2 lecturas iguales consecutivas).
  Future<void> _escanearCodigo() async {
    final resultado = await EscanerCodigoBarrasModal.abrir(context);
    if (resultado == null || resultado.isEmpty || !mounted) return;

    final producto = await _productProvider.buscarPorCodigo(resultado);
    if (!mounted) return;

    if (producto != null) {
      context.push(AppRoutes.productDetailPath(producto.id));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró producto con código: $resultado'),
          duration: const Duration(seconds: 3),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Future<void> _cargarDatos() async {
    await _productProvider.cargarCategorias();
    await _productProvider.cargarProductos(
      soloActivos: _soloActivos,
      soloConImagen: _soloConImagen,
      categoria: _categoriaSeleccionada,
      buscar: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
    );
  }

  Future<void> _refrescar() => _cargarDatos();

  void _buscar() {
    final q = _searchController.text.trim();
    _productProvider.cargarProductos(
      buscar: q.isEmpty ? null : q,
      categoria: _categoriaSeleccionada,
      soloActivos: _soloActivos,
      soloConImagen: _soloConImagen,
    );
  }

  void _limpiarFiltros() {
    setState(() {
      _searchController.clear();
      _categoriaSeleccionada = null;
      _soloActivos = true;
      _soloConImagen = false;
    });
    _cargarDatos();
  }

  Map<String, List<ProductEntity>> _agrupar(List<ProductEntity> items) {
    final grupos = <String, List<ProductEntity>>{};
    for (final p in items) {
      final cat = (p.categoria == null || p.categoria!.trim().isEmpty)
          ? 'General'
          : p.categoria!.trim();
      grupos.putIfAbsent(cat, () => []).add(p);
    }
    final keys = grupos.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {
      for (final k in keys)
        k: (grupos[k]!..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()))),
    };
  }

  @override
  Widget build(BuildContext context) {
    final hayFiltros = _categoriaSeleccionada != null || !_soloActivos || _soloConImagen;

    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Productos'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _agruparPorCategoria ? Icons.view_list : Icons.folder_outlined,
              color: AppTheme.chrome,
            ),
            onPressed: () => setState(() => _agruparPorCategoria = !_agruparPorCategoria),
            tooltip: _agruparPorCategoria ? 'Cambiar a lista A–Z' : 'Agrupar por categorías',
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
            onPressed: _escanearCodigo,
            tooltip: 'Escanear código (doble verificación)',
          ),
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: (hayFiltros || _mostrarFiltros) ? AppTheme.brandPrimary : AppTheme.chrome,
            ),
            onPressed: () => setState(() => _mostrarFiltros = !_mostrarFiltros),
            tooltip: 'Filtros',
          ),
        ],
      ),
      body: FondoAmbiental(
        child: Consumer<ProductProvider>(
          builder: (context, provider, _) {
            return Column(
              children: [
                // Barra de búsqueda
                Container(
                  color: AppTheme.surfaceElevated,
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Buscar nombre, código interno o barras...',
                      prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: AppTheme.textSecondary),
                              onPressed: () {
                                _searchController.clear();
                                _buscar();
                                setState(() {});
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppTheme.surfaceDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppTheme.brandPrimary),
                      ),
                    ),
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _buscar(),
                  ),
                ),

                // Filtros expandibles (ahora reactivos dentro del Consumer)
                if (_mostrarFiltros)
                  Container(
                    width: double.infinity,
                    color: AppTheme.surfaceElevated,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilterChip(
                          label: const Text('Solo activos'),
                          selected: _soloActivos,
                          onSelected: (val) {
                            setState(() => _soloActivos = val);
                            _cargarDatos();
                          },
                          selectedColor: AppTheme.brandPrimary.withValues(alpha: 0.25),
                        ),
                        FilterChip(
                          label: const Text('Con imagen'),
                          selected: _soloConImagen,
                          onSelected: (val) {
                            setState(() => _soloConImagen = val);
                            _buscar();
                          },
                          selectedColor: AppTheme.brandPrimary.withValues(alpha: 0.25),
                        ),
                        ...provider.categorias.map(
                          (cat) => FilterChip(
                            label: Text(cat),
                            selected: _categoriaSeleccionada == cat,
                            onSelected: (val) {
                              setState(() {
                                _categoriaSeleccionada = val ? cat : null;
                              });
                              _buscar();
                            },
                            selectedColor: AppTheme.brandPrimary.withValues(alpha: 0.25),
                          ),
                        ),
                        if (hayFiltros)
                          ActionChip(
                            label: const Text('Limpiar'),
                            onPressed: _limpiarFiltros,
                          ),
                      ],
                    ),
                  ),

                // Contenido principal
                Expanded(
                  child: _buildBody(provider),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.productCreate),
        backgroundColor: AppTheme.brandPrimary,
        child: const Icon(Icons.add, color: Color(0xFF061508)),
      ),
    );
  }

  Widget _buildBody(ProductProvider provider) {
    if (provider.isLoading && provider.productos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.productos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 54, color: AppTheme.danger),
              const SizedBox(height: 12),
              Text(
                provider.error!.message,
                style: const TextStyle(color: AppTheme.danger),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _refrescar,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.productos.isEmpty) {
      final hayBusqueda = _searchController.text.trim().isNotEmpty;
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hayBusqueda ? Icons.search_off : Icons.inventory_2_outlined,
              size: 56,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 14),
            Text(
              hayBusqueda
                  ? 'Sin resultados para "${_searchController.text.trim()}"'
                  : 'No hay productos registrados',
              style: const TextStyle(fontSize: 15, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (hayBusqueda || _categoriaSeleccionada != null || !_soloActivos || _soloConImagen) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _limpiarFiltros,
                child: const Text('Limpiar filtros'),
              ),
            ],
          ],
        ),
      );
    }

    // Vista agrupada por categorías desplegables y plegables (A–Z dentro de cada una)
    if (_agruparPorCategoria) {
      final grupos = _agrupar(provider.productos);
      final entries = grupos.entries.toList();
      final expandirAuto = _searchController.text.trim().isNotEmpty || _categoriaSeleccionada != null;

      return RefreshIndicator(
        onRefresh: _refrescar,
        color: AppTheme.brandPrimary,
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 84),
          itemCount: entries.length,
          itemBuilder: (context, idx) {
            final cat = entries[idx].key;
            final items = entries[idx].value;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: PageStorageKey('cat_$cat'),
                  initiallyExpanded: expandirAuto || idx == 0,
                  iconColor: AppTheme.brandPrimary,
                  collapsedIconColor: AppTheme.textSecondary,
                  title: Text(
                    cat,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.chrome,
                    ),
                  ),
                  subtitle: Text(
                    '${items.length} producto(s)',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                  children: items
                      .map(
                        (producto) => ProductCard(
                          producto: producto,
                          onTap: () {
                            provider.seleccionarProducto(producto);
                            context.push(AppRoutes.productDetailPath(producto.id));
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
            );
          },
        ),
      );
    }

    // Vista plana ordenada A–Z
    final ordenados = List<ProductEntity>.of(provider.productos)
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));

    return RefreshIndicator(
      onRefresh: _refrescar,
      color: AppTheme.brandPrimary,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 84),
        itemCount: ordenados.length,
        itemBuilder: (context, index) {
          final producto = ordenados[index];
          return ProductCard(
            producto: producto,
            onTap: () {
              provider.seleccionarProducto(producto);
              context.push(AppRoutes.productDetailPath(producto.id));
            },
          );
        },
      ),
    );
  }
}
