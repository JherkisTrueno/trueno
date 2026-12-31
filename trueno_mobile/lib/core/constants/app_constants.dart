/// Constantes de la aplicación Trueno Motors Mobile
class AppConstants {
  AppConstants._();

  /// Nombre de la app
  static const String appName = 'Trueno Motors';

  /// Versión de la app
  static const String appVersion = '1.0.0';

  /// URL base del backend (Trueno Motors en Render)
  static const String apiBaseUrl = 'https://trueno-lnln.onrender.com';

  /// Timeout de peticiones HTTP en segundos
  static const int httpTimeoutSeconds = 30;

  /// Debounce para búsqueda en milisegundos
  static const int searchDebounceMs = 300;

  /// TTL del caché de productos en horas
  static const int productCacheTtlHours = 24;

  /// Número máximo de reintentos en 401
  static const int maxAuthRetry = 1;

  /// Colores de marca (verde Trueno)
  static const String brandPrimaryHex = '#39E62A';
  static const String brandDarkHex = '#1B5E20';
}

/// Claves de almacenamiento seguro
class SecureStorageKeys {
  SecureStorageKeys._();

  static const String jwtToken = 'jwt_token';
  static const String userJson = 'user_json';
  static const String biometricEnabled = 'biometric_enabled';
  static const String pinHash = 'pin_hash';
}

/// Claves de configuración Hive
class HiveBoxNames {
  HiveBoxNames._();

  static const String productsBox = 'products';
  static const String categoriesBox = 'categories';
  static const String cartBox = 'cart';
  static const String settingsBox = 'settings';
}

/// Rutas de la aplicación
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String home = '/';
  static const String dashboard = '/dashboard';
  static const String products = '/products';
  static const String productDetail = '/product/:id';
  // Ruta separada (guion, no slash) para evitar conflicto con /product/:id
  static const String productCreate = '/product-create';
  static const String pos = '/pos';
  static const String posPago = '/pos/pago';
  static const String scanner = '/scanner';
  static const String inventory = '/inventory';
  static const String alerts = '/alerts';
  static const String cashRegister = '/cash-register';
  static const String settings = '/settings';

  /// Construye la ruta real de detalle de producto (para navegación).
  static String productDetailPath(int id) => '/product/$id';
}
