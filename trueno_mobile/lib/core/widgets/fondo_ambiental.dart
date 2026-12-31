import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Fondo ambiental con burbujas de vidrio flotantes y resplandor aurora,
/// adaptado a la paleta verde Trueno. Inspirado en el diseño CEOS.
///
/// Corre a 60-120 FPS mediante CustomPaint + RepaintBoundary (GPU),
/// no intercepta gestos táctiles (IgnorePointer).
class FondoAmbiental extends StatefulWidget {
  final Widget child;
  final bool conResplandor;
  final bool conBurbujas;
  final bool conAnimacion;

  const FondoAmbiental({
    super.key,
    required this.child,
    this.conResplandor = true,
    this.conBurbujas = true,
    this.conAnimacion = true,
  });

  @override
  State<FondoAmbiental> createState() => _FondoAmbientalState();
}

class _FondoAmbientalState extends State<FondoAmbiental>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.conAnimacion) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF050705),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Capa de animación ambiental (GPU aislada)
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _AmbientGlowPainter(
                  animation: _controller,
                  conResplandor: widget.conResplandor,
                  conBurbujas: widget.conBurbujas,
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Especificación precalculada de burbujas (evita instanciaciones en paint).
class _BurbujaSpec {
  final double x;
  final double startY;
  final double radius;
  final int cycles;
  final int driftHarmonic;
  final double phase;
  final int colorType;

  const _BurbujaSpec({
    required this.x,
    required this.startY,
    required this.radius,
    required this.cycles,
    required this.driftHarmonic,
    required this.phase,
    required this.colorType,
  });
}

// Burbujas con ciclos enteros y desfases armónicos para loop perfecto.
const List<_BurbujaSpec> _burbujasSpecs = [
  _BurbujaSpec(x: 0.12, startY: 0.95, radius: 26, cycles: 1, driftHarmonic: 1, phase: 0.0, colorType: 0),
  _BurbujaSpec(x: 0.88, startY: 0.70, radius: 34, cycles: 1, driftHarmonic: 1, phase: 1.5, colorType: 1),
  _BurbujaSpec(x: 0.28, startY: 0.40, radius: 18, cycles: 2, driftHarmonic: 2, phase: 2.8, colorType: 2),
  _BurbujaSpec(x: 0.76, startY: 0.25, radius: 22, cycles: 1, driftHarmonic: 1, phase: 0.8, colorType: 0),
  _BurbujaSpec(x: 0.45, startY: 1.10, radius: 36, cycles: 1, driftHarmonic: 1, phase: 3.6, colorType: 3),
  _BurbujaSpec(x: 0.62, startY: 0.55, radius: 16, cycles: 2, driftHarmonic: 2, phase: 2.1, colorType: 1),
  _BurbujaSpec(x: 0.92, startY: 1.20, radius: 28, cycles: 1, driftHarmonic: 1, phase: 4.2, colorType: 2),
];

class _AmbientGlowPainter extends CustomPainter {
  final Animation<double> animation;
  final bool conResplandor;
  final bool conBurbujas;

  /// Reloj continuo global para trayectoria fluida entre vistas.
  static final Stopwatch _globalClock = Stopwatch()..start();

  _AmbientGlowPainter({
    required this.animation,
    required this.conResplandor,
    required this.conBurbujas,
  }) : super(repaint: animation);

  // Paleta verde Trueno para las burbujas
  static const Color _verdeTrueno = Color(0xFF22C55E);
  static const Color _verdeNeon = Color(0xFF39E62A);
  static const Color _teal = Color(0xFF0D9488);
  static const Color _verdeOscuro = Color(0xFF16A34A);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final double elapsedSec = _globalClock.elapsedMilliseconds / 1000.0;
    final double t = (elapsedSec % 18.0) / 18.0;
    final double angle = t * 2 * math.pi;
    final rect = Offset.zero & size;

    // --- Resplandor aurora verde ---
    if (conResplandor) {
      // Orbe superior derecho (verde Trueno respirante)
      final verdeAlpha = 0.13 + 0.03 * math.sin(angle);
      final verdeX = 0.80 + 0.12 * math.cos(angle);
      final verdeY = -0.85 + 0.08 * math.sin(angle);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(verdeX, verdeY),
            radius: 0.85 + 0.08 * math.cos(angle),
            colors: [
              _verdeTrueno.withValues(alpha: verdeAlpha),
              _verdeTrueno.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );

      // Orbe superior izquierdo (teal)
      final tealAlpha = 0.10 + 0.02 * math.cos(angle);
      final tealX = -0.85 + 0.10 * math.sin(angle);
      final tealY = -0.55 + 0.12 * math.cos(angle);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(tealX, tealY),
            radius: 0.78 + 0.06 * math.sin(angle),
            colors: [
              _teal.withValues(alpha: tealAlpha),
              _teal.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );

      // Orbe inferior (verde oscuro)
      final oscuroAlpha = 0.08 + 0.02 * math.sin(angle * 0.8);
      final oscuroX = 0.25 + 0.15 * math.sin(angle * 0.8);
      final oscuroY = 0.90 + 0.06 * math.cos(angle * 0.8);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(oscuroX, oscuroY),
            radius: 0.88 + 0.06 * math.cos(angle),
            colors: [
              _verdeOscuro.withValues(alpha: oscuroAlpha),
              _verdeOscuro.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }

    // --- Burbujas de vidrio flotantes ---
    if (conBurbujas) {
      const double cycleRange = 1.30;

      for (final spec in _burbujasSpecs) {
        final double progress =
            (spec.startY - (t * spec.cycles * cycleRange)) % cycleRange;
        final double normalizedY = progress - 0.15;
        final double cy = normalizedY * size.height;

        final double drift =
            math.sin(angle * spec.driftHarmonic + spec.phase) * 16.0;
        final double cx = (spec.x * size.width) + drift;

        double edgeFade = 1.0;
        if (normalizedY < 0.05) {
          edgeFade = ((normalizedY - (-0.15)) / 0.20).clamp(0.0, 1.0);
        } else if (normalizedY > 0.95) {
          edgeFade = ((1.15 - normalizedY) / 0.20).clamp(0.0, 1.0);
        }
        if (edgeFade <= 0.01) continue;

        final center = Offset(cx, cy);
        final r = spec.radius * (1.0 + 0.06 * math.sin(angle + spec.phase));

        // Color según tipo (paleta verde Trueno)
        final Color mainColor;
        switch (spec.colorType) {
          case 0:
            mainColor = _verdeTrueno;
            break;
          case 1:
            mainColor = _verdeNeon;
            break;
          case 2:
            mainColor = _teal;
            break;
          default:
            mainColor = _verdeOscuro;
        }

        // Relleno translúcido esférico
        final fillAlpha = 0.09 * edgeFade;
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              radius: 0.85,
              colors: [
                mainColor.withValues(alpha: fillAlpha * 1.6),
                mainColor.withValues(alpha: fillAlpha * 0.4),
                mainColor.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.65, 1.0],
            ).createShader(Rect.fromCircle(center: center, radius: r)),
        );

        // Anillo de contorno de vidrio
        final borderAlpha = 0.24 * edgeFade;
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.35 * edgeFade),
                mainColor.withValues(alpha: borderAlpha),
                mainColor.withValues(alpha: borderAlpha * 0.3),
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(Rect.fromCircle(center: center, radius: r)),
        );

        // Destello especular 3D
        canvas.drawCircle(
          Offset(center.dx - r * 0.32, center.dy - r * 0.32),
          r * 0.16,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.30 * edgeFade)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) {
    return oldDelegate.conResplandor != conResplandor ||
        oldDelegate.conBurbujas != conBurbujas;
  }
}
