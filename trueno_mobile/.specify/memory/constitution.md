# Trueno Mobile Constitution

## Core Principles

### I. Mobile-First & User-Centric
La app móvil es el producto principal para vendedores en tienda. Cada decisión de diseño prioriza la experiencia del vendedor: flujos rápidos, escaneo confiable, respuesta táctil inmediata, y funcionamiento en condiciones reales de tienda (luz variable, manos ocupadas, red inestable).

### II. API-First Integration
La app consume exclusivamente la API REST existente (FastAPI). No hay lógica de negocio duplicada en el cliente. El backend es la única fuente de verdad. Cambios en API requieren versionado y comunicación al equipo móvil.

### III. Test-First (NON-NEGOTIABLE)
TDD obligatorio: tests escritos → usuario aprueba → tests fallan → implementar. Ciclo Red-Green-Refactor estricto.
- Unit tests: repositorios, servicios, validadores (≥80% coverage)
- Widget tests: pantallas críticas (login, POS, escáner, ficha producto)
- Integration tests: flujos E2E (escaneo→venta, ingreso stock, login biométrico)

### IV. Observabilidad y Diagnóstico
Logging estructurado en desarrollo. Crash reporting en producción (Firebase Crashlytics o similar). Métricas clave: tiempo de escaneo, latencia API, tasa de errores, retención de sesión.

### V. Simplicidad y Mantenibilidad (YAGNI)
Empieza simple. No abstracciones prematuras. Un feature = un módulo. Evita patrones complejos (BLoC/Cubit/Riverpod) hasta que el estado lo justifique. `setState` + `ChangeNotifier` + `Provider` simple son válidos para MVP.

### VI. Seguridad por Defecto
- Tokens JWT en secure storage (flutter_secure_storage / Keychain / Keystore)
- Biometría con fallback a PIN, nunca credenciales en texto plano
- Validación de certificados HTTPS (pinning opcional futuro)
- Sanitización de inputs en formularios
- Permisos mínimos: cámara, bluetooth, notificaciones, internet

## Additional Constraints

### Technology Stack (Fijado por Decisiones de Usuario)
- **Framework**: Flutter (stable channel) → compila a Android nativo (ARM64)
- **Lenguaje**: Dart 3.x
- **Estado**: Provider / ChangeNotifier (simple) → migración a Riverpod si complejidad crece
- **HTTP**: Dio con interceptors (auth, logging, retry)
- **Almacenamiento local**: Hive (caché productos, carrito, settings) + flutter_secure_storage (tokens, biometría)
- **Escáner**: mobile_scanner (Google ML Kit) - multi-formato
- **Biometría**: local_auth (huella / FaceID / credenciales dispositivo)
- **Bluetooth impresión**: blueprint / flutter_bluetooth_basic (ESC/POS)
- **Notificaciones locales**: flutter_local_notifications + workmanager
- **Imágenes**: image_picker (cámara/galería) + image (compresión)
- **Navegación**: go_router (declarativo, deep links)
- **Testing**: flutter_test (unit/widget), integration_test (E2E), mocktail (mocks)

### Platform Target
- **MVP**: Android API 24+ (Android 7.0+), arquitectura ARM64/v8a
- **Fase 2**: iOS 15+ (tras validación Android)

### Performance Standards
- Cold start < 3s (login) / < 1s (biometría)
- Escaneo → resultado < 1.5s
- API p95 < 2s en 4G/WiFi normal
- APK release < 50 MB
- Batería > 8h uso continuo (escáner + red)

### Quality Gates
- `flutter analyze` = 0 errors, 0 warnings (estricto)
- `flutter test` = 100% pass
- Coverage ≥ 80% en lógica de negocio
- No dependencias abandonadas (pub.dev score > 70, updated < 1 año)

## Development Workflow

### Git Strategy
- `main`: producción (tags vX.Y.Z)
- `develop`: integración continua
- Feature branches: `feat/###-short-name` (desde develop)
- Commits: Conventional Commits (feat, fix, chore, docs, test, refactor)
- PRs requieren: CI verde, review 1+, no warnings analyze

### Definition of Done
- Código implementado + tests unit/widget/integration pasando
- Documentación actualizada (README, CHANGELOG, comentarios públicos)
- Validación manual en device real (no solo emulador)
- Accesibilidad básica: contraste, touch targets ≥48dp, labels semánticos

## Governance

**Constitution supersedes all other practices.** Amendments requieren: documentación del cambio, aprobación del tech lead, plan de migración si breaking.

**Version**: 1.0 | **Ratified**: 2026-12-30 | **Last Amended**: 2026-12-30