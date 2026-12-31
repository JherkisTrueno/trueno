import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/di/service_locator.dart';
import 'package:trueno_mobile/core/services/update_dialog.dart';
import 'package:trueno_mobile/core/services/update_service.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/core/widgets/fondo_ambiental.dart';
import 'package:trueno_mobile/core/widgets/shell_principal.dart';
import 'package:trueno_mobile/features/alerts/presentation/pages/alerts_page.dart';
import 'package:trueno_mobile/features/alerts/presentation/providers/alerts_provider.dart';
import 'package:trueno_mobile/features/auth/presentation/pages/biometric_setup_page.dart';
import 'package:trueno_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:trueno_mobile/features/cash_register/presentation/pages/cash_register_page.dart';
import 'package:trueno_mobile/features/cash_register/presentation/providers/cash_register_provider.dart';
import 'package:trueno_mobile/features/catalog/presentation/pages/product_create_page.dart';
import 'package:trueno_mobile/features/catalog/presentation/pages/product_detail_page.dart';
import 'package:trueno_mobile/features/catalog/presentation/pages/product_list_page.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:trueno_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:trueno_mobile/features/inventory/presentation/pages/inventory_page.dart';
import 'package:trueno_mobile/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:trueno_mobile/features/pos/presentation/pages/pos_page.dart';
import 'package:trueno_mobile/features/pos/presentation/pages/pos_payment_page.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';
import 'package:trueno_mobile/features/scanner/presentation/pages/scanner_page.dart';
import 'package:trueno_mobile/features/scanner/presentation/providers/scanner_provider.dart';
import 'package:trueno_mobile/features/settings/presentation/pages/settings_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  runApp(const TruenoApp());
}

/// Navigator raíz para mostrar diálogos globales (p. ej. actualización) antes del login.
final GlobalKey<NavigatorState> _appNavigatorKey = GlobalKey<NavigatorState>();

class TruenoApp extends StatefulWidget {
  const TruenoApp({super.key});

  @override
  State<TruenoApp> createState() => _TruenoAppState();
}

class _TruenoAppState extends State<TruenoApp> with WidgetsBindingObserver {
  final UpdateService _updateService = UpdateService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _cargarSesion();
      await _verificarActualizacion();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver a primer plano, recarga datos que cambian de estado (caja, alertas).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _sincronizarDatos();
    }
  }

  void _sincronizarDatos() {
    try {
      if (!locator<AuthProvider>().isAuthenticated) return;
      locator<DashboardProvider>().cargar();
      locator<AlertsProvider>().cargar();
      locator<CashRegisterProvider>().cargarRetiros();
    } catch (_) {}
  }

  Future<void> _cargarSesion() async {
    final auth = locator<AuthProvider>();
    await auth.loadSession();
  }

  Future<void> _verificarActualizacion() async {
    final resultado = await _updateService.verificarActualizacion();
    if (!resultado.hayActualizacion) return;
    final navContext = _appNavigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;
    await UpdateDialog.mostrar(navContext, resultado);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => locator<AuthProvider>()),
        ChangeNotifierProvider<ProductProvider>(create: (_) => locator<ProductProvider>()),
        ChangeNotifierProvider<ScannerProvider>(create: (_) => locator<ScannerProvider>()),
        ChangeNotifierProvider<PosProvider>(create: (_) => crearPosProvider()),
        ChangeNotifierProvider<InventoryProvider>(create: (_) => crearInventoryProvider()),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        theme: AppTheme.appTheme,
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Router con shell de navegación inferior (5 pestañas) + rutas a pantalla completa.
final GoRouter _router = GoRouter(
  navigatorKey: _appNavigatorKey,
  initialLocation: AppRoutes.login,
  refreshListenable: locator<AuthProvider>(),
  redirect: (context, state) {
    final auth = context.read<AuthProvider>();
    final isLoggedIn = auth.isAuthenticated;
    final isGoingToLogin = state.matchedLocation == AppRoutes.login;
    final isGoingToBiometric = state.matchedLocation == '/biometric';
    final isGoingToScanner = state.matchedLocation == AppRoutes.scanner;

    if (isLoggedIn && isGoingToLogin) return AppRoutes.home;
    if (!isLoggedIn &&
        !isGoingToLogin &&
        !isGoingToBiometric &&
        !isGoingToScanner) {
      return AppRoutes.login;
    }
    return null;
  },
  routes: [
    // === Rutas a pantalla completa (fuera del shell) ===
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const FondoAmbiental(
        child: LoginPage(),
      ),
    ),
    GoRoute(
      path: '/biometric',
      builder: (context, state) => const BiometricSetupPage(),
    ),
    GoRoute(
      path: AppRoutes.scanner,
      builder: (context, state) => const ScannerPage(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: AppRoutes.cashRegister,
      builder: (context, state) => const CashRegisterPage(),
    ),
    // Detalle de producto (pantalla completa, accesible desde cualquier pestaña)
    GoRoute(
      path: AppRoutes.productDetail,
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
        return ProductDetailPage(productoId: id);
      },
    ),
    // Crear producto (pantalla completa, accesible desde catálogo e inventario)
    GoRoute(
      path: AppRoutes.productCreate,
      builder: (context, state) => const ProductCreatePage(),
    ),

    // === Shell con navegación inferior (5 pestañas) ===
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          ShellPrincipal(navigationShell: navigationShell),
      branches: [
        // Pestaña 1: Inicio (Dashboard)
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const DashboardPage(),
          ),
        ],),
        // Pestaña 2: Productos (catálogo)
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutes.products,
            builder: (context, state) => const ProductListPage(),
          ),
        ],),
        // Pestaña 3: POS (punto de venta + pago)
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutes.pos,
            builder: (context, state) => const PosPage(),
            routes: [
              GoRoute(
                path: 'pago',
                builder: (context, state) => const PosPaymentPage(),
              ),
            ],
          ),
        ],),
        // Pestaña 4: Inventario
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutes.inventory,
            builder: (context, state) => const InventoryPage(),
          ),
        ],),
        // Pestaña 5: Alertas
        StatefulShellBranch(routes: [
          GoRoute(
            path: AppRoutes.alerts,
            builder: (context, state) => const AlertsPage(),
          ),
        ],),
      ],
    ),
  ],
);
