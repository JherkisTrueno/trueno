import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';

class PosPaymentPage extends StatefulWidget {
  const PosPaymentPage({super.key});

  @override
  State<PosPaymentPage> createState() => _PosPaymentPageState();
}

class _PosPaymentPageState extends State<PosPaymentPage> {
  String _metodo = 'efectivo';
  final _montoRecibidoController = TextEditingController();
  double _vuelto = 0;

  PosProvider get _pos => context.read<PosProvider>();

  @override
  void dispose() {
    _montoRecibidoController.dispose();
    super.dispose();
  }

  void _calcularVuelto() {
    final monto = double.tryParse(_montoRecibidoController.text) ?? 0;
    setState(() { _vuelto = monto - _pos.total; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Cobrar Venta'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/pos'),
          tooltip: 'Volver',
        ),
      ),
      body: Consumer<PosProvider>(
        builder: (_, pos, __) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total: Bs ${pos.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.brandPrimary)),
                const SizedBox(height: 20),
                const Text('Método de Pago', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _metodoBtn('Efectivo', 'efectivo', Icons.money),
                    const SizedBox(width: 10),
                    _metodoBtn('QR', 'qr', Icons.qr_code),
                  ],
                ),
                if (_metodo == 'efectivo') ...[
                  const SizedBox(height: 20),
                  const Text('Monto Recibido (Bs)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _montoRecibidoController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _calcularVuelto(),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.surfaceElevated,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      prefixText: 'Bs ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Vuelto: Bs ${_vuelto.toStringAsFixed(2)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _vuelto >= 0 ? Colors.green : Colors.red)),
                ],
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: !pos.isLoading && pos.total > 0 && (_metodo != 'efectivo' || _vuelto >= 0)
                            ? () async {
                                final res = await pos.cerrarVenta(_metodo);
                                if (!context.mounted) return;
                                if (res != null) {
                                  // Refrescar catálogo compartido para que catálogo,
                                  // POS e inventario muestren el stock descontado.
                                  unawaited(
                                    context.read<ProductProvider>().cargarProductos(),
                                  );
                                  context.go('/');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Venta #${res['venta']['id']} cerrada - Bs ${res['venta']['total']}'),
                                      backgroundColor: AppTheme.success,
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(pos.error?.message ?? 'No se pudo cobrar la venta. ¿La caja está abierta?'),
                                      backgroundColor: AppTheme.danger,
                                    ),
                                  );
                                }
                              }
                            : null,
                        icon: pos.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF061508)),
                              )
                            : const Icon(Icons.check_circle),
                        label: Text(pos.isLoading ? 'Cobrando...' : 'Confirmar Venta'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandPrimary,
                          foregroundColor: const Color(0xFF061508),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _metodoBtn(String label, String valor, IconData icon) {
    final seleccionado = _metodo == valor;
    return Expanded(
      child: ChoiceChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(label)],
        ),
        selected: seleccionado,
        onSelected: (_) => setState(() { _metodo = valor; }),
        selectedColor: AppTheme.brandPrimary.withValues(alpha: 0.3),
      ),
    );
  }
}
