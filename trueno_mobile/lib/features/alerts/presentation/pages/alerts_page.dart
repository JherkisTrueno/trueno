import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trueno_mobile/core/di/service_locator.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/alerts/data/datasources/alerts_remote_datasource.dart';
import 'package:trueno_mobile/features/alerts/presentation/providers/alerts_provider.dart';

/// Pantalla de Alertas con 3 tabs: Stock Bajo, Sin Stock, Por Reponer.
class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AlertsProvider>.value(
      value: locator<AlertsProvider>()..cargar(),
      child: Scaffold(
        backgroundColor: AppTheme.surfaceDark,
        appBar: AppBar(
          title: const Text('Alertas de Inventario'),
          backgroundColor: AppTheme.surfaceElevated,
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppTheme.brandPrimary,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: 'Stock Bajo'),
              Tab(text: 'Sin Stock'),
              Tab(text: 'Por Reponer'),
            ],
          ),
        ),
        body: Consumer<AlertsProvider>(
          builder: (_, provider, __) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.error != null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
                    const SizedBox(height: 16),
                    Text(provider.error!, style: const TextStyle(color: Colors.redAccent)),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: provider.cargar, child: const Text('Reintentar')),
                  ],
                ),
              );
            }

            return TabBarView(
              controller: _tabController,
              children: [
                _buildAlertList(provider.stockBajo, 'No hay productos con stock bajo'),
                _buildAlertList(provider.ventasSinStock, 'No hay productos vendidos sin stock'),
                _buildAlertList(provider.porReponer, 'No hay productos por reponer'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAlertList(List<StockAlertModel> alertas, String mensajeVacio) {
    if (alertas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 60, color: Colors.green),
            const SizedBox(height: 16),
            Text(mensajeVacio, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AlertsProvider>().cargar(),
      color: AppTheme.brandPrimary,
      child: ListView.builder(
        itemCount: alertas.length,
        itemBuilder: (_, i) {
          final alerta = alertas[i];
          final colorPrioridad = alerta.prioridad == 'alta'
              ? Colors.red
              : alerta.prioridad == 'media'
                  ? Colors.orange
                  : Colors.yellow;

          return Card(
            color: AppTheme.surfaceElevated,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colorPrioridad.withValues(alpha: 0.2),
                child: Icon(Icons.warning, color: colorPrioridad),
              ),
              title: Text(
                alerta.nombre,
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
              ),
              subtitle: Text(
                alerta.ventasSinStock > 0
                    ? '${alerta.codigo} · Vendido sin stock ${alerta.ventasSinStock}x'
                    : '${alerta.codigo} · Stock: ${alerta.stock} / Mín: ${alerta.stockMinimo}',
                style: TextStyle(color: Colors.grey[400], fontSize: 12),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colorPrioridad.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  alerta.prioridad.toUpperCase(),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: colorPrioridad),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
