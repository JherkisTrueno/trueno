import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/widgets/fondo_ambiental.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/catalog/presentation/widgets/product_card.dart';
import 'package:trueno_mobile/features/scanner/presentation/providers/scanner_provider.dart';

/// Pantalla de listado de productos con búsqueda y filtros.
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

  /// Timer para debounce de la búsqueda en vivo (300ms).
  Timer? _busquedaDebounce;

  ProductProvider get _productProvider => context.read<ProductProvider>();
  ScannerProvider get _scannerProvider => context.read<ScannerProvider>();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _busquedaDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Búsqueda en vivo con debounce: espera 300ms tras la última tecla.
  void _onSearchChanged(String query) {
    setState(() {}); // Refresca el botón de limpiar (suffixIcon)
    _busquedaDebounce?.cancel();
    _busquedaDebounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      () => _buscar(),
    );
  }

  /// Abre el escáner de cámara y busca el producto por código escaneado.
  Future<void> _escaneearCodigo() async {
    final resultado = await context.push<String?>(AppRoutes.scanner);

    if (resultado != null && resultado.isNotEmpty) {
      // Buscar producto por código escaneado
      final producto = await _productProvider.buscarPorCodigo(resultado);

      if (producto != null && mounted) {
        // Navegar al detalle del producto encontrado
        context.push(AppRoutes.productDetailPath(producto.id));
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto no encontrado con ese código de barras'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _cargarDatos() async {
    await _productProvider.cargarProductos(
      soloActivos: _soloActivos,
      soloConImagen: _soloConImagen,
    );
    await _productProvider.cargarCategorias();
  }

  Future<void> _refrescar() async {
    await _productProvider.cargarProductos(
      buscar: _searchController.text.isEmpty ? null : _searchController.text,
      categoria: _categoriaSeleccionada,
      soloActivos: _soloActivos,
      soloConImagen: _soloConImagen,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Productos'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        actions: [
          // Botón escáner de código de barras
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
            onPressed: _escaneearCodigo,
            tooltip: 'Escanear código de barras',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => setState(() => _mostrarFiltros = !_mostrarFiltros),
            color: AppTheme.brandPrimary,
          ),
        ],
      ),
      body: FondoAmbiental(
        child: Column(
        children: [
          // Barra de búsqueda
          Container(
            color: AppTheme.surfaceElevated,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, código o categoría...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: const Icon(Icons.search, color: AppTheme.brandPrimary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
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

          // Filtros expandibles
          if (_mostrarFiltros)
            Container(
              color: AppTheme.surfaceElevated,
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Solo activos'),
                    selected: _soloActivos,
                    onSelected: (val) {
                      setState(() => _soloActivos = val);
                      _buscar();
                    },
                    selectedColor: AppTheme.brandPrimary.withOpacity(0.3),
                  ),
                  ChoiceChip(
                    label: const Text('Con imagen'),
                    selected: _soloConImagen,
                    onSelected: (val) {
                      setState(() => _soloConImagen = val);
                      _buscar();
                    },
                    selectedColor: AppTheme.brandPrimary.withOpacity(0.3),
                  ),
                  if (_productProvider.categorias.isNotEmpty) ..._productProvider
                      .categorias
                      .map((cat) => FilterChip(
                            label: Text(cat),
                            selected: _categoriaSeleccionada == cat,
                            onSelected: (val) {
                              setState(() {
                                _categoriaSeleccionada = val ? cat : null;
                              });
                              _buscar();
                            },
                            selectedColor: AppTheme.brandPrimary.withOpacity(0.3),
                          ))
                      .toList(),
                ],
              ),
            ),

          // Contenido principal
          Expanded(
            child: Consumer<ProductProvider>(
              builder: (context, provider, child) {
                if (provider.error != null && provider.productos.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 60, color: Colors.redAccent),
                        const SizedBox(height: 16),
                        Text(
                          provider.error!.message,
                          style: const TextStyle(color: Colors.redAccent),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _refrescar,
                          child: const Text('Reintentar'),
                        ),
                      ],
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
                          hayBusqueda
                              ? Icons.search_off
                              : Icons.inventory_outlined,
                          size: 60,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          hayBusqueda
                              ? 'No encontramos productos para "${_searchController.text.trim()}"'
                              : 'No hay productos registrados',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (hayBusqueda) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Intenta con otro nombre o código',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refrescar,
                  color: AppTheme.brandPrimary,
                  child: ListView.builder(
                    itemCount: provider.productos.length +
                        (provider.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == provider.productos.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final producto = provider.productos[index];
                      return ProductCard(
                        producto: producto,
                        onTap: () {
                          provider.seleccionarProducto(producto);
                          context.push(
                            AppRoutes.productDetailPath(producto.id),
                          );
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.productCreate),
        backgroundColor: AppTheme.brandPrimary,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _buscar() {
    _productProvider.cargarProductos(
      buscar: _searchController.text.isEmpty ? null : _searchController.text,
      categoria: _categoriaSeleccionada,
      soloActivos: _soloActivos,
      soloConImagen: _soloConImagen,
    );
  }
}
