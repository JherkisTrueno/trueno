# Research: App Móvil Trueno Motors

**Fecha**: 2026-12-30
**Feature**: specs/001-trueno-mobile-app
**Plan**: [plan.md](./plan.md)

---

## R-01: mobile_scanner Integration

**Decision**: Usar `mobile_scanner` (paquete oficial Google, basado en ML Kit) como única dependencia de escaneo.

**Rationale**:
- Mantenido por Google, actualizaciones frecuentes
- Soporta nativamente: EAN-13, UPC-A, Code 128, Code 39, QR, DataMatrix, PDF417
- API simple: `MobileScannerController`, `BarcodeCapture` stream
- Permite: torch toggle, zoom, cámara frontal/trasera, galería (via `image_picker` fallback)
- Compatible Android API 24+

**Alternatives Considered**:
| Paquete | Pros | Contras | Decisión |
|---------|------|---------|----------|
| `barcode_scan2` | Simple, fork mantenido | Wrapper ML Kit, menos control | Rechazado |
| `qr_code_scanner` | Solo QR, ligero | No soporta barras 1D | Rechazado |
| `google_ml_kit` directo | Control total | Más boilerplate, versión beta | Rechazado |

**Implementation Notes**:
```dart
// Permisos AndroidManifest.xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera.any" android:required="true" />

// Uso básico
MobileScanner(
  controller: MobileScannerController(
    formats: [BarcodeFormat.ean13, BarcodeFormat.upcA, BarcodeFormat.code128, BarcodeFormat.code39, BarcodeFormat.qrCode],
    torchEnabled: false,
    facing: CameraFacing.back,
  ),
  onDetect: (capture) {
    final barcode = capture.barcodes.firstWhereOrNull((b) => b.rawValue != null);
    if (barcode != null) {
      // Haptic feedback
      HapticFeedback.mediumImpact();
      // Navegar/usar barcode.rawValue
    }
  },
)
```

**Edge Cases**:
- Cámara sin permiso → mostrar rationale + abrir settings
- Códigos dañados/pequeños → UI con zoom (pinch), torch button, botón "Usar galería"
- Múltiples códigos en vista → tomar el más central/grande
- Lifecycle: pausar controller en `dispose`, resume en `resume`

---

## R-02: local_auth Biometric Flow

**Decision**: `local_auth` v2.x con `BiometricPrompt` (Android) / `LocalAuthentication` (iOS futuro). Fallback a PIN de 4 dígitos guardado en `flutter_secure_storage`.

**Rationale**:
- API unificada cross-platform
- Soporta: huella, FaceID, iris, credenciales dispositivo (PIN/patrón)
- `authenticate(localizedReason: "...")` retorna `bool`
- `getAvailableBiometrics()` para UI condicional

**Alternatives Considered**:
| Enfoque | Pros | Contras |
|---------|------|---------|
| `flutter_secure_storage` solo PIN | Simple, sin biometría | Menos UX, usuario debe recordar PIN |
| `local_auth` + crypto (encryptedSharedPreferences) | Llave derivada de biometría | Complejidad extra, no necesario para token JWT |

**Implementation Notes**:
```dart
// Setup biometría tras login
final canAuthenticate = await localAuth.canCheckBiometrics;
final available = await localAuth.getAvailableBiometrics();
if (canAuthenticate && available.isNotEmpty) {
  final didAuth = await localAuth.authenticate(
    localizedReason: 'Habilita biometría para acceso rápido',
    options: AuthenticationOptions(biometricOnly: false, stickyAuth: true),
  );
  if (didAuth) {
    await secureStorage.write(key: 'biometric_enabled', value: 'true');
    // Opcional: guardar PIN fallback
  }
}

// Desbloqueo app
if (await secureStorage.read(key: 'biometric_enabled') == 'true') {
  final didAuth = await localAuth.authenticate(
    localizedReason: 'Accede a Trueno Motors',
    options: AuthenticationOptions(biometricOnly: false),
  );
  if (didAuth) {
    // Token válido → navegar a Home
  } else {
    // Fallback: login manual
  }
}
```

**Edge Cases**:
- Biometría no disponible / no enrollada → solo login manual
- Lockout (demasiados intentos) → fallback automático a PIN/manual
- Cambio de huella/FaceID en settings del SO → `canCheckBiometrics` sigue true, pero auth falla → manejar error y re-registrar
- Token JWT expirado (24h) → biometría pasa pero API 401 → interceptor detecta → logout suave → re-login biométrico

---

## R-03: flutter_secure_storage + Hive Sync

**Decision**: Dos capas separadas sin migración automática:
- `flutter_secure_storage`: `jwt_token`, `user_json`, `biometric_enabled`, `pin_hash` (fallback)
- `Hive` (boxes): `products_cache`, `categories_cache`, `cart_persisted`, `app_settings`

**Rationale**:
- Separación de preocupaciones: secretos vs caché
- `flutter_secure_storage` usa Keystore (Android) / Keychain (iOS) - hardware-backed
- Hive es rápido, sin encriptación nativa (datos no sensibles)
- Limpieza en logout: borrar secure storage keys + clear Hive boxes

**Alternatives Considered**:
| Enfoque | Pros | Contras |
|---------|------|---------|
| Hive encriptado (HiveAesCipher) | Una sola DB | Key management compleja, performance |
| `shared_preferences` + secure_storage | Simple | `shared_preferences` no encriptado, datos mezclados |

**Implementation Notes**:
```dart
// SecureStorageService
class SecureStorageService {
  final FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );
  
  Future<void> saveAuth(String token, User user) async {
    await _storage.write(key: 'jwt_token', value: token);
    await _storage.write(key: 'user_json', value: jsonEncode(user.toJson()));
  }
  
  Future<void> clearAuth() async {
    await _storage.deleteAll();
  }
}

// HiveService
class HiveService {
  static const boxes = ['products', 'categories', 'cart', 'settings'];
  
  Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait(boxes.map((b) => Hive.openBox(b)));
  }
  
  Future<void> clearCache() async {
    await Future.wait(boxes.map((b) => Hive.box(b).clear()));
  }
}

// Logout
Future<void> logout() async {
  await secureStorage.clearAuth();
  await hiveService.clearCache();
  // Navegar a Login
}
```

---

## R-04: Dio Interceptor Chain

**Decision**: Chain ordenado: Connectivity → Auth → Retry(401) → Logging → Error Mapping.

**Rationale**:
- Conectividad primero: falla rápido si offline (MVP solo online)
- Auth inyecta Bearer token automáticamente
- Retry en 401: un solo intento de re-login silencioso (biométrico) antes de logout
- Logging solo debug: pretty print request/response
- Error mapping: convierte `DioException` → `AppFailure` tipado

**Implementation Notes**:
```dart
// Orden en Dio
dio.interceptors.addAll([
  ConnectivityInterceptor(),      // 1. Check connectivity
  AuthInterceptor(storage),       // 2. Add Bearer token
  RetryInterceptor(authRepo),     // 3. Handle 401 (max 1 retry)
  LoggingInterceptor(),           // 4. Pretty logs (kDebugMode)
  ErrorMappingInterceptor(),      // 5. Map to AppFailure
]);

// AuthInterceptor
class AuthInterceptor extends Interceptor {
  final SecureStorageService _storage;
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.read(key: 'jwt_token');
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }
}

// RetryInterceptor (401)
class RetryInterceptor extends Interceptor {
  final AuthRepository _authRepo;
  int _retryCount = 0;
  
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 && _retryCount == 0) {
      _retryCount++;
      final success = await _authRepo.silentReauth(); // biometric re-login
      if (success) {
        // Reintentar request original
        final opts = Options(
          method: err.requestOptions.method,
          headers: err.requestOptions.headers,
        );
        final response = await dio.request(
          err.requestOptions.path,
          data: err.requestOptions.data,
          queryParameters: err.requestOptions.queryParameters,
          options: opts,
        );
        handler.resolve(response);
        _retryCount = 0;
        return;
      }
    }
    _retryCount = 0;
    handler.next(err);
  }
}
```

---

## R-05: Bluetooth ESC/POS Printing

**Decision**: `blueprint` (flutter_bluetooth_basic fork mantenido) para discovery, bonding y escritura raw bytes ESC/POS.

**Rationale**:
- API simple: `BluetoothPrinter.discover()`, `connect()`, `write(bytes)`
- Soporta impresoras térmicas estándar (58mm/80mm)
- ESC/POS commands bien documentados
- Fallback: `share_plus` para enviar ticket como texto/imagen a WhatsApp/Email

**Alternatives Considered**:
| Paquete | Pros | Contras |
|---------|------|---------|
| `flutter_bluetooth_serial` | Clásico, SPProfile | Solo RFCOMM clásico, no BLE, mantenimiento bajo |
| `esc_pos_printer` | Genera comandos ESC/POS | Requiere `bluetooth` separado, más capas |
| `printing` + `pdf` | Genera PDF, imprime via sistema | No control directo ESC/POS, requiere app sistema |

**Implementation Notes**:
```dart
// Ticket ESC/POS básico (58mm = 32 chars/line aprox)
List<int> generateTicketBytes(ReceiptData data) {
  final bytes = <int>[];
  final encoder = EscPosEncoder();
  
  // Init
  bytes.addAll(encoder.init());
  
  // Header
  bytes.addAll(encoder.setAlign(Align.center));
  bytes.addAll(encoder.text('TRUENO MOTORS\n', styles: [TextStyle.bold, TextStyle.fontSize(2)]));
  bytes.addAll(encoder.text('Uyuni - Bolivia\n\n', styles: [TextStyle.fontSize(1)]));
  
  // Venta info
  bytes.addAll(encoder.setAlign(Align.left));
  bytes.addAll(encoder.text('Venta #${data.saleId}\n'));
  bytes.addAll(encoder.text('Fecha: ${data.date}\n'));
  bytes.addAll(encoder.text('Vendedor: ${data.seller}\n'));
  bytes.addAll(encoder.hr());
  
  // Items
  for (final item in data.items) {
    bytes.addAll(encoder.text('${item.name}\n'));
    bytes.addAll(encoder.text('  ${item.qty} x Bs ${item.price} = Bs ${item.subtotal}\n'));
  }
  bytes.addAll(encoder.hr());
  
  // Totales
  bytes.addAll(encoder.setAlign(Align.right));
  bytes.addAll(encoder.text('TOTAL: Bs ${data.total}\n', styles: [TextStyle.bold]));
  bytes.addAll(encoder.text('Método: ${data.paymentMethod}\n'));
  bytes.addAll(encoder.text('Recibo: ${data.receiptQr}\n\n'));
  
  // Footer
  bytes.addAll(encoder.setAlign(Align.center));
  bytes.addAll(encoder.text('¡Gracias por su compra!\n'));
  
  // Cut
  bytes.addAll(encoder.cut());
  
  return bytes;
}
```

**Edge Cases**:
- Impresora no emparejada → abrir settings Bluetooth del SO
- Desconexión mid-print → reintentar connect + reprint
- Papel agotado / tapa abierta → escuchar status callbacks (si impresora soporta)
- Fallback share: `Share.share(ticketText, subject: 'Ticket Venta #$saleId')`

---

## R-06: Workmanager + Local Notifications

**Decision**: `workmanager` (periodic task cada 30 min) + `flutter_local_notifications` (canales Android, acciones tap).

**Rationale**:
- Workmanager usa JobScheduler / WorkManager nativo - respeta Doze mode
- `flutter_local_notifications` soporta canales, prioridad, acciones, big text
- Background fetch verifica alertas → si hay nuevas → notificación

**Implementation Notes**:
```dart
// workmanager callback (top-level function)
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == 'checkAlerts') {
      final api = ApiService(); // sin DI, instancia simple
      final alerts = await api.getAlertasResumen();
      if (alerts.totalStockBajo > 0 || alerts.totalSinStock > 0) {
        await NotificationService.show(
          id: 1,
          title: 'Alertas de Inventario',
          body: '${alerts.totalStockBajo} stock bajo, ${alerts.totalSinStock} sin stock',
          payload: 'alerts',
        );
      }
    }
    return Future.value(true);
  });
}

// Registro en main.dart
await Workmanager().initialize(callbackDispatcher);
await Workmanager().registerPeriodicTask(
  'checkAlerts',
  'checkAlerts',
  frequency: Duration(minutes: 30),
  constraints: Constraints(networkType: NetworkType.connected),
);

// Notification tap handler
flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails().then((details) {
  if (details?.notificationResponse?.payload == 'alerts') {
    router.go('/alerts');
  }
});
```

**Edge Cases**:
- Battery optimization → guiar usuario a "Sin restricciones" para la app
- Notificación duplicada → usar `id` fijo (1) + `show()` sobrescribe
- App killed → Workmanager sigue ejecutando (Android 8+)
- Permiso notificaciones denegado → no mostrar, solo badge en app

---

## R-07: Image Compression Pipeline

**Decision**: `image_picker` (cámara/galería) → `image` package (resize 800px max, JPEG 80%) → multipart upload.

**Rationale**:
- `image` package: pure Dart, sin dependencias nativas, rápido
- 800px ancho suficiente para catálogo (thumbnails + vista detalle)
- 80% JPEG: balance calidad/tamaño (~100-300KB vs 2-5MB original)
- Corrección EXIF orientation automática

**Implementation Notes**:
```dart
Future<Uint8List> compressImage(XFile pickedFile) async {
  final bytes = await pickedFile.readAsBytes();
  final image = decodeImage(bytes);
  
  // Resize manteniendo aspect ratio
  final resized = copyResize(image, width: 800);
  
  // Encode JPEG 80%
  final compressed = encodeJpg(resized, quality: 80);
  
  return Uint8List.fromList(compressed);
}

// Upload multipart
Future<String> uploadImage(Uint8List bytes, String filename) async {
  final formData = FormData.fromMap({
    'archivo': MultipartFile.fromBytes(bytes, filename: filename, contentType: MediaType('image', 'jpeg')),
  });
  final response = await dio.post('/productos/upload-imagen', data: formData);
  return response.data['url'];
}
```

---

## R-08: Go_router + Nested Navigation

**Decision**: `go_router` con `StatefulShellRoute.indexedStack` para bottom tabs + drawer + modals full-screen.

**Rationale**:
- `indexedStack` preserva estado de cada tab (scroll, texto, carrito)
- Rutas declarativas, deep links nativos
- Route guards via `redirect` (auth required)
- Modals (scanner, payment) como rutas `fullscreenDialog: true`

**Implementation Notes**:
```dart
final router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) {
    final loggedIn = authProvider.isAuthenticated;
    final goingToLogin = state.matchedLocation == '/login';
    if (!loggedIn && !goingToLogin) return '/login';
    if (loggedIn && goingToLogin) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_,__) => LoginPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => ScaffoldWithNavBar(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_,__) => DashboardPage())]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/products', builder: (_,__) => ProductListPage(), routes: [
            GoRoute(path: 'detail/:id', builder: (_,s) => ProductDetailPage(id: s.pathParameters['id']!)),
            GoRoute(path: 'create', builder: (_,__) => ProductFormPage()),
            GoRoute(path: 'edit/:id', builder: (_,s) => ProductFormPage(id: s.pathParameters['id'])),
          ]),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/pos', builder: (_,__) => PosPage(), routes: [
            GoRoute(path: 'scanner', builder: (_,__) => ScannerPage(), fullscreenDialog: true),
            GoRoute(path: 'payment', builder: (_,s) => PaymentModal(saleId: s.extra as int), fullscreenDialog: true),
          ]),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/inventory', builder: (_,__) => InventoryPage(), routes: [
            GoRoute(path: 'entry', builder: (_,__) => StockEntryPage()),
            GoRoute(path: 'adjustment', builder: (_,__) => StockAdjustmentPage()),
            GoRoute(path: 'transfer', builder: (_,__) => StockTransferPage()),
            GoRoute(path: 'history/:id', builder: (_,s) => ProductHistoryPage(id: int.parse(s.pathParameters['id']!))),
          ]),
        ]),
      ],
    ),
    GoRoute(path: '/alerts', builder: (_,__) => AlertsPage()),
    GoRoute(path: '/cash-register', builder: (_,__) => CashRegisterPage()),
    GoRoute(path: '/settings', builder: (_,__) => SettingsPage()),
  ],
);
```

---

## R-09: API Contract Validation

**Decision**: `freezed` + `json_serializable` para models inmutables + `dart_json_schema` para validación runtime opcional.

**Rationale**:
- Freezed: copyWith, union types, pattern matching, inmutabilidad
- json_serializable: code gen, cero boilerplate
- Validación runtime solo en debug: `assert(Validator.validate(json))`
- Backend Pydantic = fuente de verdad; generar models Dart desde OpenAPI spec (futuro)

**Implementation Notes**:
```dart
// product_model.freezed.dart
@freezed
class Product with _$Product {
  const factory Product({
    required int id,
    required String codigo,
    required String nombre,
    String? descripcion,
    String? categoria,
    String? imagenUrl,
    required double precio1,
    double? precio2,
    double? precio3,
    double? precio4,
    required int stock,
    required int stockBodega,
    required int stockMinimo,
    required int ventasSinStock,
    required String ubicacion,
    required bool activo,
    @Default([]) List<int> alternativaIds,
    required DateTime fechaCreacion,
    required DateTime fechaEdicion,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) => _$ProductFromJson(json);
}

// Validator (debug only)
class ProductValidator {
  static bool validate(Map<String, dynamic> json) {
    // Required fields check
    return json['id'] != null && json['codigo'] != null && json['nombre'] != null;
  }
}
```

---

## R-10: CI/CD for Flutter Android

**Decision**: GitHub Actions workflow: `analyze` → `test` → `build-apk` → `upload-artifact` → optional `firebase-distribution`.

**Rationale**:
- GitHub Actions: nativo, gratis para repos públicos/privados (minutos incluidos)
- Jobs paralelos: analyze + test simultáneos
- APK debug + release (separate artifacts)
- Firebase App Distribution: tester feedback sin Play Store

**Implementation Notes**:
```yaml
# .github/workflows/ci.yml
name: CI
on: [push, pull_request]

jobs:
  analyze:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: '3.24', channel: 'stable' }
      - run: flutter pub get
      - run: flutter analyze

  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: '3.24', channel: 'stable' }
      - run: flutter pub get
      - run: flutter test --coverage
      - uses: codecov/codecov-action@v4
        with: { files: coverage/lcov.info }

  build-apk:
    needs: [analyze, test]
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: '3.24', channel: 'stable' }
      - run: flutter pub get
      - run: flutter build apk --release --split-per-abi
      - uses: actions/upload-artifact@v4
        with: { name: apk-release, path: build/app/outputs/flutter-apk/*.apk }
```

---

## Summary: All Research Resolved

| Task | Decision | Key Package/Tool |
|------|----------|------------------|
| R-01 | mobile_scanner (ML Kit) | `mobile_scanner` |
| R-02 | local_auth + PIN fallback | `local_auth`, `flutter_secure_storage` |
| R-03 | Dual storage (secure + Hive) | `flutter_secure_storage`, `hive` |
| R-04 | Dio interceptors chain | `dio` |
| R-05 | blueprint + share fallback | `blueprint`, `share_plus` |
| R-06 | workmanager + local_notifications | `workmanager`, `flutter_local_notifications` |
| R-07 | image_picker + image (800px/80%) | `image_picker`, `image` |
| R-08 | go_router + StatefulShellRoute | `go_router` |
| R-09 | freezed + json_serializable | `freezed`, `json_serializable` |
| R-10 | GitHub Actions + Firebase | `actions`, `firebase_app_distribution` |

Todas las decisiones técnicas están alineadas con la Constitution y el Spec. Proceder a Phase 1 Design.