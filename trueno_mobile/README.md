# Trueno Mobile - App de Inventario y Ventas

App móvil en Flutter para **Trueno Motors** (tienda de repuestos de motos, Uyuni, Bolivia).
Complementa la aplicación web: los vendedores pueden usar ambas según disponibilidad.

## Características

- 🔐 **Autenticación**: Login JWT + biometría (huella/FaceID) persistente en el dispositivo
- 📷 **Escáner de códigos de barras**: EAN-13, UPC-A, Code 128, Code 39, QR (cámara del dispositivo)
- 🛒 **Punto de Venta (POS)**: Búsqueda de productos, carrito, cobro en efectivo (con vuelto) y QR
- 📦 **Gestión de inventario**: Ingreso de stock, ajuste por conteo físico, traslado bodega→tienda
- 🏷️ **Catálogo de productos**: Listado, búsqueda, filtros, detalle con precios y stock
- 📊 **Dashboard**: KPIs de ventas, estado de caja y alertas (próximamente)
- 🔔 **Alertas**: Stock bajo, productos sin stock (próximamente)
- 💵 **Caja**: Turnos y retiros (próximamente)

## Stack Técnico

- **Framework**: Flutter 3.50.4 (stable) / Dart 3.x
- **Estado**: Provider + ChangeNotifier (YAGNI)
- **HTTP**: Dio con interceptores (auth Bearer, retry 401, logging)
- **Storage**: Hive (caché) + flutter_secure_storage (JWT, biometría)
- **Escáner**: mobile_scanner (Google ML Kit)
- **Biometría**: local_auth
- **Navegación**: go_router con route guards
- **Imágenes**: image_picker + image (compresión 800px/80%)
- **DI**: get_it (service locator)
- **Testing**: flutter_test + mocktail

## Arquitectura

Clean Architecture simplificada por feature:

```
lib/
├── core/                    # Constantes, errores, red, storage, tema, DI
├── features/
│   ├── auth/                # Login, biometría, sesión
│   ├── catalog/             # Productos (listado, detalle, búsqueda)
│   ├── pos/                 # Punto de venta (carrito, cobro)
│   ├── inventory/           # Inventario (ingreso, ajuste, traslado)
│   ├── scanner/             # Escáner de códigos de barras
│   ├── alerts/              # Alertas de stock
│   ├── dashboard/           # KPIs
│   ├── cash_register/       # Caja
│   └── settings/            # Configuración
└── main.dart                # Entry point, router, providers
```

Cada feature tiene: `data/` (datasources, models, repositories), `domain/` (entities, repositories, usecases), `presentation/` (pages, providers, widgets).

## Backend

- **URL**: https://trueno-lnln.onrender.com
- **API**: REST FastAPI (mismos endpoints que la app web)
- **Autenticación**: JWT Bearer token

## Desarrollo

### Prerrequisitos

- Flutter SDK 3.50.4+
- Java JDK 21 (con `javac`)
- Android SDK (API 34+)
- Dispositivo Android físico (API 24+) para cámara, biometría y Bluetooth

### Configuración

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs  # si se generan archivos
```

### Ejecutar

```bash
flutter run
```

### Tests

```bash
flutter test                    # todos los tests
flutter test test/unit/         # solo unitarios
flutter test test/widget/       # solo widget
flutter analyze                 # análisis estático
```

### Build APK

```bash
flutter build apk --debug                          # debug
flutter build apk --release --split-per-abi        # release (por ABI)
```

## CI/CD

GitHub Actions (`.github/workflows/ci.yml`):
1. **Analyze & Test**: `flutter analyze` + `flutter test` en cada push/PR
2. **Build APK**: Genera APK debug y lo sube como artifact (descargable de Actions)
3. **Build Release**: En push a `main`, genera APK release y crea GitHub Release

## Actualizaciones de la App

La app consulta `GET /configuracion/version-app` al iniciar para verificar si hay
una nueva versión disponible (ver spec, RF de auto-actualización).

## Notas

- **Impresión de tickets**: Postergada hasta contar con impresora térmica Bluetooth.
  Mientras tanto, el recibo se muestra en pantalla.
- **Modo offline**: No implementado en MVP (requiere conexión).
- **Roles**: Todo vendedor puede gestionar todo el inventario por el momento.
