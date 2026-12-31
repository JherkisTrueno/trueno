import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/network/api_client.dart';
import 'package:trueno_mobile/core/storage/secure_storage.dart';
import 'package:trueno_mobile/core/services/image_service.dart';
import 'package:trueno_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:trueno_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:trueno_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:trueno_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:trueno_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:trueno_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:trueno_mobile/features/catalog/data/datasources/product_remote_datasource.dart';
import 'package:trueno_mobile/features/catalog/data/repositories/product_repository_impl.dart';
import 'package:trueno_mobile/features/catalog/domain/repositories/product_repository.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/listar_categorias_usecase.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/listar_productos_usecase.dart';
import 'package:trueno_mobile/features/catalog/domain/usecases/obtener_producto_por_codigo_usecase.dart';
import 'package:trueno_mobile/features/catalog/presentation/providers/product_provider.dart';
import 'package:trueno_mobile/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:trueno_mobile/features/alerts/presentation/providers/alerts_provider.dart';
import 'package:trueno_mobile/features/cash_register/presentation/providers/cash_register_provider.dart';
import 'package:trueno_mobile/features/inventory/data/datasources/inventory_remote_datasource.dart';
import 'package:trueno_mobile/features/inventory/data/repositories/inventory_repository_impl.dart';
import 'package:trueno_mobile/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:trueno_mobile/features/inventory/domain/usecases/ingresar_stock_usecase.dart';
import 'package:trueno_mobile/features/inventory/presentation/providers/inventory_provider.dart';
import 'package:trueno_mobile/features/pos/data/datasources/pos_remote_datasource.dart';
import 'package:trueno_mobile/features/pos/data/repositories/pos_repository_impl.dart';
import 'package:trueno_mobile/features/pos/domain/repositories/pos_repository.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/abrir_venta_usecase.dart';
import 'package:trueno_mobile/features/pos/domain/usecases/agregar_producto_venta_usecase.dart';
import 'package:trueno_mobile/features/pos/presentation/providers/pos_provider.dart';
import 'package:trueno_mobile/features/scanner/data/repositories/scanner_repository_impl.dart';
import 'package:trueno_mobile/features/scanner/domain/repositories/scanner_repository.dart';
import 'package:trueno_mobile/features/scanner/domain/usecases/escaneear_codigo_usecase.dart';
import 'package:trueno_mobile/features/scanner/presentation/providers/scanner_provider.dart';

/// Instancia global del service locator.
final locator = GetIt.instance;

/// Registra todos los servicios del proyecto.
/// Llamar desde main() antes de runApp().
Future<void> setupLocator() async {
  // Core
  locator.registerLazySingleton(() => SecureStorage());
  final secureStorage = locator<SecureStorage>();

  // Dio client con interceptores
  ApiClient.init(secureStorage);

  // Auth datasources (registrar con tipo de interfaz para que locator<Interfaz>() funcione)
  locator.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(locator<Dio>()),
  );
  locator.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(secureStorage),
  );

  // Auth repository
  locator.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: locator<AuthRemoteDataSource>(),
      localDataSource: locator<AuthLocalDataSource>(),
    ),
  );

  // Auth usecases
  locator.registerLazySingleton(() => LoginUseCase(locator<AuthRepository>()));
  locator.registerLazySingleton(() => LogoutUseCase(locator<AuthRepository>()));

  // Auth provider (singleton: misma instancia en MultiProvider y en loadSession)
  locator.registerLazySingleton(
    () => AuthProvider(
      repository: locator<AuthRepository>(),
      loginUseCase: locator<LoginUseCase>(),
      logoutUseCase: locator<LogoutUseCase>(),
    ),
  );

  // Catalog datasources
  locator.registerLazySingleton<ProductRemoteDataSource>(
    () => ProductRemoteDataSourceImpl(locator<Dio>()),
  );

  // Catalog repository
  locator.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(
      remoteDataSource: locator<ProductRemoteDataSource>(),
    ),
  );

  // Catalog provider
  locator.registerFactory(
    () => ProductProvider(
      repository: locator<ProductRepository>(),
      listarProductosUseCase: ListarProductosUseCase(
        locator<ProductRepository>(),
      ),
      obtenerProductoPorCodigoUseCase: ObtenerProductoPorCodigoUseCase(
        locator<ProductRepository>(),
      ),
      listarCategoriasUseCase: ListarCategoriasUseCase(
        locator<ProductRepository>(),
      ),
    ),
  );

  // Scanner repository
  locator.registerLazySingleton<ScannerRepository>(
    () => ScannerRepositoryImpl(),
  );

  // Scanner usecase
  locator.registerLazySingleton(
    () => EscanearCodigoUseCase(locator<ScannerRepository>()),
  );

  // Scanner provider
  locator.registerFactory(
    () => ScannerProvider(
      escanearCodigoUseCase: locator<EscanearCodigoUseCase>(),
    ),
  );

  // POS provider
  locator.registerFactory(
    () => crearPosProvider(),
  );

  // Inventory provider
  locator.registerFactory(
    () => crearInventoryProvider(),
  );

  // Image service
  locator.registerLazySingleton(() => ImageService());

  // === Providers globales (singletons) para sincronización al resumed ===
  // Se registran como singleton para que main.dart pueda recargarlos
  // cuando la app vuelve a primer plano (sync caja/alertas entre web y móvil).
  locator.registerLazySingleton(() => crearDashboardProvider());
  locator.registerLazySingleton(() => crearAlertsProvider());
  locator.registerLazySingleton(() => crearCashRegisterProvider());
}
