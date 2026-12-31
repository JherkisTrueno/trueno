import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/di/service_locator.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/cash_register/presentation/providers/cash_register_provider.dart';

/// Pantalla de Caja: abrir/cerrar turno y registrar retiros.
class CashRegisterPage extends StatelessWidget {
  const CashRegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CashRegisterProvider>.value(
      value: locator<CashRegisterProvider>()..cargarRetiros(),
      child: const _CashRegisterView(),
    );
  }
}

class _CashRegisterView extends StatelessWidget {
  const _CashRegisterView();

  String _fmtBs(double n) => 'Bs ${n.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Caja'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.home),
          tooltip: 'Volver',
        ),
      ),
      body: Consumer<CashRegisterProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading && provider.retiros.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Acciones de turno
              const Text(
                'Turno de Caja',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _mostrarDialogAbrirCaja(context, provider),
                      icon: const Icon(Icons.lock_open),
                      label: const Text('Abrir Turno'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _mostrarDialogCerrarCaja(context, provider),
                      icon: const Icon(Icons.lock),
                      label: const Text('Cerrar Turno'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Registrar retiro
              const Text(
                'Registrar Retiro',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => _mostrarDialogRetiro(context, provider),
                icon: const Icon(Icons.add_circle),
                label: const Text('Nuevo Retiro / Gasto'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.brandPrimary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 24),

              // Lista de retiros
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Retiros (últimos 30 días)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  Text(
                    'Total: ${_fmtBs(provider.totalRetiros)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.orange),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (provider.retiros.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No hay retiros registrados', style: TextStyle(color: Colors.grey)),
                  ),
                )
              else
                ...provider.retiros.map((retiro) => Card(
                      color: AppTheme.surfaceElevated,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.remove_circle, color: Colors.orange),
                        title: Text(
                          retiro.motivo,
                          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                        subtitle: Text(
                          '${retiro.categoria.toUpperCase()} · ${retiro.usuarioNombre} · ${_formatearFecha(retiro.fecha)}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 12),
                        ),
                        trailing: Text(
                          '-${_fmtBs(retiro.monto)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.orange),
                        ),
                      ),
                    ),),
            ],
          );
        },
      ),
    );
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')} ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }

  void _mostrarDialogAbrirCaja(BuildContext context, CashRegisterProvider provider) {
    final controller = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text('Abrir Turno de Caja', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Monto Inicial (Bs)',
            labelStyle: TextStyle(color: Colors.grey[400]),
            filled: true,
            fillColor: AppTheme.surfaceDark,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final monto = double.tryParse(controller.text) ?? 0;
              Navigator.pop(ctx);
              final ok = await provider.abrirCaja(monto);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Turno abierto correctamente' : provider.error ?? 'Error'),
                    backgroundColor: ok ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
  }

  void _mostrarDialogCerrarCaja(BuildContext context, CashRegisterProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text('Cerrar Turno', style: TextStyle(color: Colors.white)),
        content: const Text(
          '¿Estás seguro de cerrar el turno de caja?\n\nSe generará un backup automático.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await provider.cerrarCaja();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Turno cerrado correctamente' : provider.error ?? 'Error'),
                    backgroundColor: ok ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Cerrar Turno'),
          ),
        ],
      ),
    );
  }

  void _mostrarDialogRetiro(BuildContext context, CashRegisterProvider provider) {
    final montoController = TextEditingController();
    final motivoController = TextEditingController();
    String categoria = 'personal';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          title: const Text('Registrar Retiro', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: montoController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Monto (Bs)',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  filled: true,
                  fillColor: AppTheme.surfaceDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: categoria,
                dropdownColor: AppTheme.surfaceDark,
                decoration: InputDecoration(
                  labelText: 'Categoría',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  filled: true,
                  fillColor: AppTheme.surfaceDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: ['personal', 'casa', 'tienda', 'otro']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setDialogState(() => categoria = v ?? 'personal'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: motivoController,
                decoration: InputDecoration(
                  labelText: 'Motivo',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  filled: true,
                  fillColor: AppTheme.surfaceDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final monto = double.tryParse(montoController.text) ?? 0;
                final motivo = motivoController.text.trim();
                if (monto <= 0 || motivo.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Completa monto y motivo')),
                  );
                  return;
                }
                Navigator.pop(ctx);
                final ok = await provider.registrarRetiro(monto, categoria, motivo);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok ? 'Retiro registrado' : provider.error ?? 'Error'),
                      backgroundColor: ok ? Colors.green : Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
