import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/di/service_locator.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/widgets/fondo_ambiental.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:trueno_mobile/features/dashboard/domain/entities/dashboard_entity.dart';
import 'package:trueno_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';

/// Pantalla de Dashboard con KPIs, estado de caja y acciones rápidas.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<DashboardProvider>.value(
      value: locator<DashboardProvider>()..cargar(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  String _fmtBs(double n) => 'Bs ${n.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<DashboardProvider>().cargar(),
            tooltip: 'Actualizar',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push(AppRoutes.settings),
            tooltip: 'Configuración',
          ),
        ],
      ),
      body: FondoAmbiental(
        child: Consumer<DashboardProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading && provider.datos.ventasHoy == 0) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 60, color: Colors.redAccent),
                  const SizedBox(height: 16),
                  Text(provider.error!, style: const TextStyle(color: Colors.redAccent)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: provider.cargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final datos = provider.datos;
          final caja = provider.estadoCaja;

          final usuario = context.watch<AuthProvider>().user;
          final nombreUsuario = usuario?.nombre ?? usuario?.username ?? 'Vendedor';

          return RefreshIndicator(
            onRefresh: provider.cargar,
            color: AppTheme.brandPrimary,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Saludo con nombre de usuario
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.brandPrimary.withValues(alpha: 0.2),
                      child: Text(
                        nombreUsuario.isNotEmpty ? nombreUsuario[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: AppTheme.brandPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '¡Hola, $nombreUsuario!',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            'Turno de caja y ventas de hoy',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Estado de caja
                _buildCajaCard(context, provider, caja),
                const SizedBox(height: 16),

                // KPIs de ventas
                const Text(
                  'Ventas',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.chrome),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildKpiCard('Hoy', _fmtBs(datos.ventasHoy), '${datos.ventasHoyCantidad} transacciones', AppTheme.brandPrimary),
                    const SizedBox(width: 12),
                    _buildKpiCard('Última semana', _fmtBs(datos.ventasUltimaSemana), '${datos.ventasUltimaSemanaCantidad} ventas', AppTheme.info),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildKpiCard('Último mes', _fmtBs(datos.ventasUltimoMes), '${datos.ventasUltimoMesCantidad} ventas', AppTheme.warning),
                    const SizedBox(width: 12),
                    _buildKpiCard('Promedio diario', _fmtBs(datos.promedioDiario), 'Bs/día', AppTheme.brandAccent),
                  ],
                ),
                const SizedBox(height: 24),

                // Alertas
                const Text(
                  'Alertas de Inventario',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.chrome),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildAlertaCard(
                      'Stock Bajo',
                      datos.productosStockBajo,
                      Icons.warning_amber,
                      AppTheme.warning,
                      () => context.go(AppRoutes.alerts),
                    ),
                    const SizedBox(width: 12),
                    _buildAlertaCard(
                      'Sin Stock Vendidos',
                      datos.productosVentasSinStock,
                      Icons.remove_shopping_cart,
                      AppTheme.danger,
                      () => context.go(AppRoutes.alerts),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Acciones rápidas
                const Text(
                  'Acciones Rápidas',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 12),
                _buildAccionCard(
                  icon: Icons.point_of_sale,
                  label: 'Nueva Venta (POS)',
                  color: AppTheme.brandPrimary,
                  onTap: () => context.go(AppRoutes.pos),
                ),
                const SizedBox(height: 8),
                _buildAccionCard(
                  icon: Icons.qr_code_scanner,
                  label: 'Escanear Producto',
                  color: Colors.cyan,
                  onTap: () => context.push(AppRoutes.scanner),
                ),
                const SizedBox(height: 8),
                _buildAccionCard(
                  icon: Icons.inventory,
                  label: 'Gestionar Inventario',
                  color: Colors.amber,
                  onTap: () => context.go(AppRoutes.inventory),
                ),
                const SizedBox(height: 8),
                _buildAccionCard(
                  icon: Icons.attach_money,
                  label: 'Caja',
                  color: Colors.purpleAccent,
                  onTap: () => context.push(AppRoutes.cashRegister),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildCajaCard(BuildContext context, DashboardProvider provider, CashShiftEntity? caja) {
    final abierta = provider.cajaAbierta;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: abierta ? Colors.green.withValues(alpha: 0.5) : Colors.grey.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(
            abierta ? Icons.lock_open : Icons.lock,
            color: abierta ? Colors.green : Colors.grey,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  abierta ? 'Caja ABIERTA' : 'Caja CERRADA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: abierta ? Colors.green : Colors.grey,
                  ),
                ),
                if (abierta && caja != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Esperado en caja: ${_fmtBs(caja.totalEsperadoCaja)}',
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  Text(
                    'Efectivo: ${_fmtBs(caja.ingresosEfectivo)} · QR: ${_fmtBs(caja.ingresosQr)}',
                    style: const TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                ],
              ],
            ),
          ),
          if (!abierta)
            TextButton(
              onPressed: () => context.push(AppRoutes.cashRegister),
              child: const Text('Abrir'),
            ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String titulo, String valor, String sub, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: TextStyle(fontSize: 12, color: Colors.grey[400])),
            const SizedBox(height: 6),
            Text(valor, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertaCard(String titulo, int cantidad, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text('$cantidad', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
              Text(titulo, style: TextStyle(fontSize: 12, color: Colors.grey[400])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
