import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';

/// Shell principal con navegación inferior de accesos directos (iconos).
/// Inspirado en el diseño CEOS: barra inferior con 5 secciones principales.
class ShellPrincipal extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const ShellPrincipal({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: AppTheme.surfaceElevated,
          indicatorColor: AppTheme.brandPrimary.withValues(alpha: 0.18),
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard, color: AppTheme.brandPrimary),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2, color: AppTheme.brandPrimary),
              label: 'Productos',
            ),
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale, color: AppTheme.brandPrimary),
              label: 'POS',
            ),
            NavigationDestination(
              icon: Icon(Icons.warehouse_outlined),
              selectedIcon: Icon(Icons.warehouse, color: AppTheme.brandPrimary),
              label: 'Inventario',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications, color: AppTheme.brandPrimary),
              label: 'Alertas',
            ),
          ],
        ),
      ),
    );
  }
}
