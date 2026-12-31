import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';

/// Modal de escaneo de código de barras / QR con cámara y fallback manual.
///
/// Inspirado en el diseño CEOS: bottom sheet con cámara, marco guía,
/// linterna, y modo de ingreso manual cuando la cámara no está disponible.
///
/// Uso:
/// ```dart
/// final codigo = await EscanerCodigoBarrasModal.abrir(context);
/// if (codigo != null) { /* usar codigo */ }
/// ```
class EscanerCodigoBarrasModal extends StatefulWidget {
  const EscanerCodigoBarrasModal({super.key});

  /// Abre el escáner y retorna el código leído (o null si el usuario cancela).
  static Future<String?> abrir(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const EscanerCodigoBarrasModal(),
    );
  }

  @override
  State<EscanerCodigoBarrasModal> createState() => _EscanerCodigoBarrasModalState();
}

class _EscanerCodigoBarrasModalState extends State<EscanerCodigoBarrasModal> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
    ],
  );

  bool _procesado = false;
  bool _linternaActiva = false;
  bool _modoManual = false;
  String? _ultimoCandidato;
  int _lecturasIguales = 0;
  final TextEditingController _manualController = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_procesado) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      // Exige 2 lecturas iguales consecutivas para evitar números erróneos en códigos pequeños
      if (raw == _ultimoCandidato) {
        _lecturasIguales++;
      } else {
        setState(() {
          _ultimoCandidato = raw;
          _lecturasIguales = 1;
        });
      }
      if (_lecturasIguales >= 2) {
        _procesado = true;
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(raw);
      }
      return;
    }
  }

  Future<void> _toggleLinterna() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _linternaActiva = !_linternaActiva);
    } catch (_) {}
  }

  void _confirmarManual() {
    final code = _manualController.text.trim();
    if (code.isNotEmpty) {
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.72;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          // === Barra superior ===
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.qr_code_scanner, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _modoManual
                        ? 'Ingresar código manualmente'
                        : 'Escanear código de barras',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (!_modoManual)
                  IconButton(
                    icon: Icon(
                      _linternaActiva ? Icons.flashlight_on : Icons.flashlight_off,
                      color: _linternaActiva ? Colors.amber : Colors.white,
                    ),
                    tooltip: 'Linterna',
                    onPressed: _toggleLinterna,
                  ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // === Área principal: cámara o ingreso manual ===
          Expanded(
            child: _modoManual
                ? Container(
                    color: AppTheme.surfaceDark,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _manualController,
                          autofocus: true,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Código de barras / SKU',
                            hintText: 'Ej. 7751234567890',
                            prefixIcon: Icon(Icons.barcode_reader),
                          ),
                          onSubmitted: (_) => _confirmarManual(),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _confirmarManual,
                          icon: const Icon(Icons.search),
                          label: const Text('Usar este código'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.brandPrimary,
                            foregroundColor: const Color(0xFF052E16),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _controller,
                        onDetect: _onDetect,
                        errorBuilder: (context, error, child) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.no_photography,
                                    color: Colors.white70,
                                    size: 48,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No se pudo acceder a la cámara.\n'
                                    'Verifica los permisos o ingresa el código manualmente.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 16),
                                  TextButton.icon(
                                    onPressed: () => setState(() => _modoManual = true),
                                    icon: const Icon(Icons.keyboard, color: Colors.white),
                                    label: const Text(
                                      'Ingresar manualmente',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      // Marco guía central
                      Center(
                        child: Container(
                          width: 260,
                          height: 140,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppTheme.brandPrimary, width: 2.5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      // Instrucción inferior
                      Positioned(
                        bottom: 18,
                        left: 20,
                        right: 20,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _ultimoCandidato != null
                                  ? 'Confirmando: $_ultimoCandidato...'
                                  : 'Apunta firme al código (2 lecturas para evitar errores)',
                              style: const TextStyle(fontSize: 12, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),

          // === Pie: cambio a modo manual / cámara ===
          Container(
            color: AppTheme.surfaceElevated,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => setState(() => _modoManual = !_modoManual),
                icon: Icon(
                  _modoManual ? Icons.photo_camera : Icons.keyboard,
                  color: Colors.white,
                ),
                label: Text(
                  _modoManual
                      ? 'Volver a usar la cámara'
                      : 'Ingresar código manualmente',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
