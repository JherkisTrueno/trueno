import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trueno_mobile/core/services/image_service.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/utils/text_utils.dart';
import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/widgets/escaner_codigo_barras_modal.dart';

/// Pantalla de creación de nuevo producto con todos los campos de la web:
/// información básica, precios, stock, imagen (URL/cámara/galería) y alternativas.
class ProductCreatePage extends StatefulWidget {
  const ProductCreatePage({super.key});

  @override
  State<ProductCreatePage> createState() => _ProductCreatePageState();
}

class _ProductCreatePageState extends State<ProductCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _codigoController = TextEditingController();
  final _codigoBarrasController = TextEditingController();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _categoriaController = TextEditingController();
  final _precio1Controller = TextEditingController();
  final _precio2Controller = TextEditingController();
  final _precio3Controller = TextEditingController();
  final _precio4Controller = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _stockBodegaController = TextEditingController(text: '0');
  final _stockMinimoController = TextEditingController(text: '5');
  final _imagenUrlController = TextEditingController();
  final _busquedaAlternativaController = TextEditingController();

  String _ubicacion = 'tienda';
  bool _guardando = false;
  bool _subiendoImagen = false;
  String? _imagenLocalPreview;
  final List<ProductEntity> _alternativasSeleccionadas = [];

  final ImageService _imageService = GetIt.instance<ImageService>();

  ProductProvider get _provider => context.read<ProductProvider>();

  @override
  void initState() {
    super.initState();
    // Cargar productos y categorías para alternativas y autocompletado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.cargarProductos();
      _provider.cargarCategorias();
    });
  }

  @override
  void dispose() {
    _codigoController.dispose();
    _codigoBarrasController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    _categoriaController.dispose();
    _precio1Controller.dispose();
    _precio2Controller.dispose();
    _precio3Controller.dispose();
    _precio4Controller.dispose();
    _stockController.dispose();
    _stockBodegaController.dispose();
    _stockMinimoController.dispose();
    _imagenUrlController.dispose();
    _busquedaAlternativaController.dispose();
    super.dispose();
  }

  /// Sube una imagen desde cámara o galería.
  Future<void> _subirImagen(ImageSource source) async {
    setState(() => _subiendoImagen = true);
    try {
      XFile? archivo;
      if (source == ImageSource.camera) {
        archivo = await _imageService.tomarFoto();
      } else {
        archivo = await _imageService.elegirDeGaleria();
      }

      if (archivo != null) {
        final url = await _imageService.subirImagen(archivo);
        setState(() {
          _imagenUrlController.text = url;
          _imagenLocalPreview = url;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Imagen subida correctamente'),
              backgroundColor: AppTheme.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir la imagen: $e'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _subiendoImagen = false);
    }
  }

  /// Escanea y coloca el código de barras en el campo dedicado (separado del código interno).
  Future<void> _escanearCodigoBarras() async {
    final codigo = await EscanerCodigoBarrasModal.abrir(context);
    if (codigo != null && mounted) {
      setState(() => _codigoBarrasController.text = codigo);
      final existente = _provider.productos.any(
        (p) => (p.codigoBarras ?? '').toLowerCase() == codigo.toLowerCase(),
      );
      if (existente) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Atención: el código de barras $codigo ya está asignado'),
            backgroundColor: AppTheme.warning,
          ),
        );
      }
    }
  }

  /// Agrega una alternativa seleccionada.
  void _agregarAlternativa(ProductEntity producto) {
    if (!_alternativasSeleccionadas.any((p) => p.id == producto.id)) {
      setState(() => _alternativasSeleccionadas.add(producto));
    }
    _busquedaAlternativaController.clear();
  }

  void _quitarAlternativa(ProductEntity producto) {
    setState(() => _alternativasSeleccionadas.removeWhere((p) => p.id == producto.id));
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    final producto = await _provider.crearProducto(
      codigo: _codigoController.text.trim(),
      codigoBarras: _codigoBarrasController.text.trim().isEmpty
          ? null
          : _codigoBarrasController.text.trim(),
      nombre: _nombreController.text.trim(),
      descripcion: _descripcionController.text.trim().isEmpty
          ? null
          : _descripcionController.text.trim(),
      categoria:
          _categoriaController.text.trim().isEmpty ? null : _categoriaController.text.trim(),
      imagenUrl: _imagenUrlController.text.trim().isEmpty
          ? null
          : _imagenUrlController.text.trim(),
      precio1: double.tryParse(_precio1Controller.text) ?? 0,
      precio2: _precio2Controller.text.trim().isEmpty
          ? null
          : double.tryParse(_precio2Controller.text),
      precio3: _precio3Controller.text.trim().isEmpty
          ? null
          : double.tryParse(_precio3Controller.text),
      precio4: _precio4Controller.text.trim().isEmpty
          ? null
          : double.tryParse(_precio4Controller.text),
      stockInicial: int.tryParse(_stockController.text) ?? 0,
      stockBodegaInicial: int.tryParse(_stockBodegaController.text) ?? 0,
      stockMinimo: int.tryParse(_stockMinimoController.text) ?? 5,
      ubicacion: _ubicacion,
      alternativaIds: _alternativasSeleccionadas.map((p) => p.id).toList(),
    );

    setState(() => _guardando = false);

    if (mounted) {
      if (producto != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Producto "${producto.nombre}" creado correctamente'),
            backgroundColor: AppTheme.success,
          ),
        );
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_provider.error?.message ?? 'Error al crear el producto'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Nuevo Producto'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // === Sección: Información básica ===
            _buildSectionTitle('Información básica'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _codigoController,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Código interno *',
                hintText: 'Ej: FOC-20W',
                prefixIcon: Icon(Icons.tag, color: AppTheme.brandPrimary),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'El código interno es obligatorio' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _codigoBarrasController,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Código de barras (opcional)',
                hintText: 'Escanea o escribe el número del empaque',
                prefixIcon: const Icon(Icons.barcode_reader, color: AppTheme.info),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner, color: AppTheme.brandPrimary),
                  tooltip: 'Escanear código de barras',
                  onPressed: _escanearCodigoBarras,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombreController,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                hintText: 'Ej: Foco LED 20W H4',
                prefixIcon: Icon(Icons.label, color: AppTheme.brandPrimary),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'El nombre es obligatorio' : null,
            ),
            const SizedBox(height: 16),
            Autocomplete<String>(
              optionsBuilder: (textEditingValue) {
                final q = textEditingValue.text.trim();
                final cats = context.read<ProductProvider>().categorias;
                if (q.isEmpty) return cats;
                return cats.where((c) => coincideSinAcentos(c, q));
              },
              onSelected: (selection) => _categoriaController.text = selection,
              fieldViewBuilder: (ctx, ctrl, focusNode, onSubmit) {
                if (ctrl.text != _categoriaController.text && _categoriaController.text.isNotEmpty) {
                  ctrl.text = _categoriaController.text;
                }
                return TextFormField(
                  controller: ctrl,
                  focusNode: focusNode,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    hintText: 'Busca una existente o escribe una nueva',
                    prefixIcon: Icon(Icons.category, color: AppTheme.brandPrimary),
                    helperText: 'Si no existe coincidencia, se crea automáticamente',
                  ),
                  onChanged: (v) => _categoriaController.text = v,
                );
              },
              optionsViewBuilder: (ctx, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: AppTheme.surfaceElevated,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200, maxWidth: 340),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (_, idx) {
                        final opt = options.elementAt(idx);
                        return ListTile(
                          dense: true,
                          title: Text(opt, style: const TextStyle(color: AppTheme.textPrimary)),
                          onTap: () => onSelected(opt),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descripcionController,
              style: const TextStyle(color: AppTheme.textPrimary),
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                hintText: 'Compatibilidad, marca, notas...',
                prefixIcon: Icon(Icons.description, color: AppTheme.brandPrimary),
              ),
            ),
            const SizedBox(height: 28),

            // === Sección: Precios ===
            _buildSectionTitle('Precios (Bs)'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _precio1Controller,
              style: const TextStyle(color: AppTheme.textPrimary),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Precio 1 *',
                prefixIcon: Icon(Icons.attach_money, color: AppTheme.brandPrimary),
              ),
              validator: (v) {
                final precio = double.tryParse(v ?? '');
                if (precio == null || precio <= 0) return 'Precio inválido';
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _precio2Controller,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Precio 2'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _precio3Controller,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Precio 3'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _precio4Controller,
              style: const TextStyle(color: AppTheme.textPrimary),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Precio 4 (opcional)'),
            ),
            const SizedBox(height: 28),

            // === Sección: Stock ===
            _buildSectionTitle('Stock'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock Tienda',
                      prefixIcon: Icon(Icons.storefront, color: AppTheme.brandPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stockBodegaController,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock Bodega',
                      prefixIcon: Icon(Icons.warehouse, color: AppTheme.info),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stockMinimoController,
              style: const TextStyle(color: AppTheme.textPrimary),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Stock Mínimo (para alertas)',
                prefixIcon: Icon(Icons.warning_amber, color: AppTheme.warning),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _ubicacion,
              dropdownColor: AppTheme.surfaceContainer,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Ubicación inicial',
                prefixIcon: Icon(Icons.place, color: AppTheme.brandPrimary),
              ),
              items: const [
                DropdownMenuItem(value: 'tienda', child: Text('Tienda')),
                DropdownMenuItem(value: 'bodega', child: Text('Bodega')),
              ],
              onChanged: (v) => setState(() => _ubicacion = v ?? 'tienda'),
            ),
            const SizedBox(height: 28),

            // === Sección: Imagen ===
            _buildSectionTitle('Imagen del producto'),
            const SizedBox(height: 12),
            _buildSeccionImagen(),
            const SizedBox(height: 28),

            // === Sección: Alternativas compatibles ===
            _buildSectionTitle('Alternativas compatibles'),
            const SizedBox(height: 8),
            const Text(
              'Si este producto no tiene stock, se sugerirán estos como alternativas en el POS.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            _buildSeccionAlternativas(),
            const SizedBox(height: 32),

            // === Botón guardar ===
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF052E16)),
                      )
                    : const Icon(Icons.save),
                label: Text(_guardando ? 'Guardando...' : 'Guardar Producto'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.brandPrimary,
                  foregroundColor: const Color(0xFF052E16),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// Sección de imagen: preview + URL + botones de cámara/galería.
  Widget _buildSeccionImagen() {
    final urlActual = _imagenUrlController.text.trim();
    final previewUrl = _imagenLocalPreview ?? (urlActual.isNotEmpty ? urlActual : null);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          // Preview de la imagen
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: previewUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      previewUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildImagenPlaceholder(),
                    ),
                  )
                : _buildImagenPlaceholder(),
          ),
          const SizedBox(height: 12),
          // Campo URL
          TextFormField(
            controller: _imagenUrlController,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'URL de imagen',
              hintText: 'https://...',
              isDense: true,
              prefixIcon: Icon(Icons.link, size: 18),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          // Botones de cámara y galería
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _subiendoImagen ? null : () => _subirImagen(ImageSource.camera),
                  icon: _subiendoImagen
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt, size: 18),
                  label: const Text('Cámara'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.brandPrimary,
                    side: const BorderSide(color: AppTheme.borderSubtle),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _subiendoImagen ? null : () => _subirImagen(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library, size: 18),
                  label: const Text('Galería'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.info,
                    side: const BorderSide(color: AppTheme.borderSubtle),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagenPlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 40, color: AppTheme.textMuted),
        SizedBox(height: 8),
        Text(
          'Sin imagen',
          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
      ],
    );
  }

  /// Sección de alternativas: chips de seleccionadas + buscador.
  Widget _buildSeccionAlternativas() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Alternativas seleccionadas (chips)
          if (_alternativasSeleccionadas.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _alternativasSeleccionadas.map((p) {
                return Chip(
                  label: Text(p.nombre, style: const TextStyle(fontSize: 12)),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () => _quitarAlternativa(p),
                  backgroundColor: AppTheme.brandPrimary.withValues(alpha: 0.15),
                  side: BorderSide(color: AppTheme.brandPrimary.withValues(alpha: 0.4)),
                  labelStyle: const TextStyle(color: AppTheme.textPrimary),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          // Buscador de alternativas
          TextField(
            controller: _busquedaAlternativaController,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o código...',
              isDense: true,
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: _busquedaAlternativaController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _busquedaAlternativaController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          // Resultados del buscador
          if (_busquedaAlternativaController.text.trim().isNotEmpty)
            _buildResultadosAlternativas(),
        ],
      ),
    );
  }

  /// Resultados del buscador de alternativas.
  Widget _buildResultadosAlternativas() {
    final query = _busquedaAlternativaController.text.trim().toLowerCase();
    final seleccionadosIds = _alternativasSeleccionadas.map((p) => p.id).toSet();

    final candidatos = _provider.productos
        .where((p) =>
            !seleccionadosIds.contains(p.id) &&
            (p.nombre.toLowerCase().contains(query) ||
                p.codigo.toLowerCase().contains(query)),)
        .take(5)
        .toList();

    if (candidatos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'No se encontraron productos',
          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
      );
    }

    return Column(
      children: candidatos.map((p) {
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(p.nombre, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
          subtitle: Text(
            '${p.codigo} · Bs ${p.precio1.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.add_circle, color: AppTheme.brandPrimary),
            onPressed: () => _agregarAlternativa(p),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
      ),
    );
  }
}
