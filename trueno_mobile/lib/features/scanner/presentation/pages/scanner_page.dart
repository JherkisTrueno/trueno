import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/scanner/data/repositories/scanner_repository_impl.dart';

/// Pantalla de escáner de códigos de barras usando cámara del dispositivo.
/// Soporta: EAN-13, UPC-A, Code 128, Code 39, QR Code.
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  MobileScannerController? _cameraController;
  bool _torchEnabled = false;
  bool _isProcessing = false;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _cameraController = MobileScannerController(
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.upcA,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.qrCode,
      ],
      torchEnabled: false,
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  /// Maneja la detección de un código de barras.
  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    Barcode? barcode;
    for (final b in barcodes) {
      if (b.rawValue != null && b.rawValue!.isNotEmpty) {
        barcode = b;
        break;
      }
    }

    if (barcode != null && barcode.rawValue != null) {
      _isProcessing = true;

      // Haptic feedback al detectar código válido
      HapticFeedback.mediumImpact();

      // Retornar el resultado al navegar de regreso
      Navigator.of(context).pop(barcode.rawValue);
    }
  }

  /// Alterna el flash/torch de la cámara.
  Future<void> _toggleTorch() async {
    try {
      await _cameraController?.toggleTorch();
      setState(() {
        _torchEnabled = !_torchEnabled;
      });
    } catch (_) {
      // Si no se puede activar el torch, ignorar silenciosamente
    }
  }

  /// Cambia entre cámara frontal y trasera.
  Future<void> _switchCamera() async {
    try {
      await _cameraController?.switchCamera();
    } catch (_) {}
  }

  /// Selecciona una imagen de la galería para escanear (opcional).
  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (image != null && mounted) {
        // Nota: mobile_scanner no escanea imágenes de galería directamente.
        // Se mostraría un mensaje informativo.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Escaneo de galería no disponible en esta versión'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (_) {}
  }

  /// Cierra el escáner sin resultado (cancelar).
  void _cerrar() {
    Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Vista de la cámara
          MobileScanner(
            controller: _cameraController,
            onDetect: _onDetect,
          ),

          // Overlay con área de escaneo y controles
          _buildOverlay(),

          // Barra superior con controles
          _buildTopBar(),

          // Barra inferior con acciones
          _buildBottomBar(),
        ],
      ),
    );
  }

  /// Overlay con el marco de escaneo centrado.
  Widget _buildOverlay() {
    return Center(
      child: Container(
        width: 280,
        height: 280,
        decoration: BoxDecoration(
          border: Border.all(
            color: AppTheme.brandPrimary,
            width: 3,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.qr_code_scanner,
                color: AppTheme.brandPrimary,
                size: 48,
              ),
              const SizedBox(height: 8),
              Text(
                'Enfoque el código de barras',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Barra superior con cerrar, torch y cambiar cámara.
  Widget _buildTopBar() {
    return Positioned(
      top: 40,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Cerrar
          _buildIconButton(
            icon: Icons.close,
            label: 'Cerrar',
            onTap: _cerrar,
          ),
          // Torch
          _buildIconButton(
            icon: _torchEnabled ? Icons.flash_on : Icons.flash_off,
            label: _torchEnabled ? 'Luz ON' : 'Luz OFF',
            onTap: _toggleTorch,
          ),
          // Cambiar cámara
          _buildIconButton(
            icon: Icons.switch_camera,
            label: 'Cámara',
            onTap: _switchCamera,
          ),
        ],
      ),
    );
  }

  /// Barra inferior con opción de galería.
  Widget _buildBottomBar() {
    return Positioned(
      bottom: 40,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(25),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.image,
                color: Colors.white,
              ),
              onPressed: _pickFromGallery,
              tooltip: 'Galería',
            ),
          ),
        ],
      ),
    );
  }

  /// Botón de icono con etiqueta.
  Widget _buildIconButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 28),
            onPressed: onTap,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(10),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
