# Implementation Plan: App Móvil Trueno Motors

**Branch**: `feat/001-trueno-mobile-app` | **Date**: 2026-12-30 | **Spec**: [spec.md](./spec.md)

## Summary

Desarrollar app móvil Flutter nativa para Android que permita a vendedores de Trueno Motors (repuestos motos, Uyuni) realizar ventas POS y gestión completa de inventario usando cámara para escanear códigos de barras, con autenticación JWT + biometría persistente. Consume API REST FastAPI existente. MVP solo online, Android API 24+.

## Technical Context

**Language/Version**: Dart 3.x (Flutter stable channel)

**Primary Dependencies**:
- `flutter` (SDK)
- `provider` / `change_notifier` (estado simple)
- `dio` (HTTP client con interceptors)
- `hive` + `hive_flutter` (caché local clave-valor)
- `flutter_secure_storage` (tokens JWT, flags biometría)
- `mobile_scanner` (Google ML Kit - escáner multi-formato)
- `local_auth` (biometría huella/FaceID/PIN dispositivo)
- `flutter_local_notifications` + `workmanager` (alertas locales background)
- `go_router` (navegación declarativa)
- `image_picker` + `image` (cámara/galería + compresión)
- `blueprint` / `flutter_bluetooth_basic` (Bluetooth ESC/POS)
- `intl` (formato números/fechas es-BO)
- `mocktail` (mocks para tests)

**Storage**:
- Local: Hive (caché productos, categorías, carrito persistente, settings) + flutter_secure_storage (JWT, biometría habilitada, PIN fallback)
- Remoto: API FastAPI (SQLite/PostgreSQL) - fuente de verdad única

**Testing**:
- Unit: `flutter_test` + `mocktail` (repos, services, validators)
- Widget: `flutter_test` (pantallas: login, POS, escáner, ficha producto, alertas)
- Integration: `integration_test` (flujos E2E en device real)
- Coverage objetivo: ≥80% lógica de negocio

**Target Platform**: Android API 24+ (Android 7.0+), ARM64/v8a. MVP solo Android.

**Project Type**: mobile-app (Flutter) + API consumer (FastAPI existente)

**Performance Goals**:
- Cold start login < 3s, biometría < 1s
- Escaneo → ficha producto < 1.5s
- API p95 < 2s en 4G/WiFi normal
- APK release < 50 MB
- Batería > 8h uso continuo (escáner + red)

**Constraints**:
- Solo online (MVP sin modo offline)
- Backend URL: https://trueno-lnln.onrender.com
- JWT expira 24h sin refresh endpoint → re-login biométrico automático
- CORS backend configurado para origen móvil
- Impresión ticket POSTERGADA (no hay impresora todavía)
- Red móvil/WiFi disponible en tienda

**Scale/Scope**:
- ~5-10 vendedores concurrentes
- ~500-2000 productos en catálogo
- ~10-50 ventas/día
- ~5-10 pantallas principales + modals

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Mobile-First & User-Centric | ✅ Pass | Spec centrada en flujos vendedor |
| II. API-First Integration | ✅ Pass | Solo consume API existente |
| III. Test-First | ✅ Pass | Plan incluye unit/widget/integration |
| IV. Observabilidad | ✅ Pass | Crashlytics + logging estructurado |
| V. Simplicidad (YAGNI) | ✅ Pass | Provider simple, sin over-engineering |
| VI. Seguridad por Defecto | ✅ Pass | Secure storage, biometría, HTTPS |
| Tech Stack Fijado | ✅ Pass | Decisiones de usuario documentadas |
| Performance Standards | ✅ Pass | Métricas específicas en spec |
| Quality Gates | ✅ Pass | analyze=0, test=100%, coverage≥80% |

**No violations** - proceed to Phase 0.

## Project Structure

### Documentation (this feature)

```text
specs/001-trueno-mobile-app/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   ├── api-endpoints.md
│   └── data-schemas.md
└── tasks.md             # Phase 2 output (/speckit-tasks command)
```

### Source Code (repository root)

```text
# Flutter Mobile App (Option 3: Mobile + API)
trueno_mobile/
├── lib/
│   ├── main.dart                    # App entry, router, providers
│   ├── core/
│   │   ├── constants/               # API base URL, keys, enums
│   │   ├── errors/                  # Exceptions, failure types
│   │   ├── network/                 # Dio client, interceptors, connectivity
│   │   ├── storage/                 # Hive boxes, secure storage wrapper
│   │   ├── theme/                   # Material 3 theme (verde Trueno)
│   │   ├── utils/                   # Formateadores, validadores, helpers
│   │   └── di/                      # Dependency injection (get_it/service_locator)
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── datasources/     # auth_remote_datasource, auth_local_datasource
│   │   │   │   ├── models/          # user_model, login_request/response
│   │   │   │   └── repositories/    # auth_repository_impl
│   │   │   ├── domain/
│   │   │   │   ├── entities/        # user_entity
│   │   │   │   ├── repositories/    # auth_repository (abstract)
│   │   │   │   └── usecases/        # login, logout, check_biometric, enable_biometric
│   │   │   └── presentation/
│   │   │       ├── pages/           # login_page, biometric_setup_page
│   │   │       ├── providers/       # auth_provider (ChangeNotifier)
│   │   │       └── widgets/         # biometric_prompt, login_form
│   │   ├── catalog/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # product_list_page, product_detail_page, search_delegate
│   │   ├── pos/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # pos_page, cart_sheet, payment_modal, scanner_overlay
│   │   ├── inventory/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # inventory_page, stock_entry_page, adjustment_page, transfer_page, history_page
│   │   ├── alerts/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # alerts_page (tabs), notification_service
│   │   ├── dashboard/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # dashboard_page, kpi_cards, cash_register_card
│   │   ├── cash_register/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # cash_register_page, open_shift_modal, close_shift_modal, withdrawal_page
│   │   ├── settings/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/        # settings_page, account_page, api_config_dialog
│   │   └── shared/
│   │       ├── widgets/             # buttons, cards, badges, loaders, empty_states
│   │       └── extensions/          # context, string, num extensions
│   └── l10n/                        # ARB files (es, opcional en)
├── test/
│   ├── unit/
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── catalog/
│   │   │   ├── pos/
│   │   │   ├── inventory/
│   │   │   ├── alerts/
│   │   │   ├── dashboard/
│   │   │   └── cash_register/
│   │   └── core/
│   ├── widget/
│   │   ├── auth/
│   │   ├── catalog/
│   │   ├── pos/
│   │   ├── inventory/
│   │   └── alerts/
│   └── integration/
│       ├── login_flow_test.dart
│       ├── pos_sale_flow_test.dart
│       ├── inventory_stock_flow_test.dart
│       └── biometric_flow_test.dart
├── android/
│   ├── app/src/main/
│   │   ├── AndroidManifest.xml      # Permisos: camera, bluetooth, internet, notifications, biometric
│   │   └── res/xml/                 # network_security_config, backup_rules
│   └── build.gradle.kts
├── pubspec.yaml
├── analysis_options.yaml            # Lint estricto (flutter_lints + custom)
└── README.md
```

**Structure Decision**: Clean Architecture simplificada por feature (data/domain/presentation) con core compartido. Cada feature es independiente y testeable. `provider` + `ChangeNotifier` para estado simple; migración a Riverpod solo si complejidad lo justifica (principio YAGNI).

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| (none) | - | - |

---

## Phase 0: Research Tasks

*Generated from Technical Context unknowns and integration points.*

| Task ID | Research Topic | Questions to Resolve |
|---------|---------------|---------------------|
| R-01 | **mobile_scanner integration** | Best practices for camera permissions, torch toggle, gallery picker fallback, haptic feedback on scan, handling rotation/resume |
| R-02 | **local_auth biometric flow** | Android BiometricPrompt vs FingerprintManager compatibility, fallback PIN storage (secure), handling lockout, crypto-based auth vs device credential |
| R-03 | **flutter_secure_storage + Hive sync** | Encryption keys management, migration strategy, clearing on logout, coexistence with Hive boxes |
| R-04 | **Dio interceptor chain** | Auth interceptor (inject Bearer), retry on 401 (single re-login attempt), logging (pretty), connectivity check before request |
| R-05 | **Bluetooth ESC/POS printing** | Device discovery/bonding, ESC/POS command set for ticket format, handling disconnection mid-print, fallback share intent |
| R-06 | **Workmanager + local_notifications** | Periodic background fetch (15-30min), battery optimization whitelist, notification channels, tap action deep link |
| R-07 | **Image compression pipeline** | Target size (800px max, 80% JPEG), memory handling large images, EXIF orientation correction |
| R-08 | **Go_router + nested navigation** | Bottom tabs + drawer + modals + scanner full-screen, deep links for notifications, route guards (auth) |
| R-09 | **API contract validation** | Runtime validation of JSON responses (freezed/json_serializable + validators), handling schema drift |
| R-10 | **CI/CD for Flutter Android** | GitHub Actions: analyze, test, build APK, upload artifact, optional Firebase App Distribution |

---

## Phase 1: Design Artifacts

### 1. Data Model (`data-model.md`)

Extract entities from spec → define fields, relationships, validation rules, state transitions.

**Entities**: User, Product, Sale, SaleItem, InventoryMovement, CashShift, CashWithdrawal, StockAlert, Receipt, AppSettings

### 2. Contracts (`contracts/`)

**`api-endpoints.md`**: Map each spec requirement to backend endpoint (method, path, request/response schema, auth, error codes).

**`data-schemas.md`**: JSON schemas for all DTOs (request/response) using backend Pydantic models as source of truth.

### 3. Quickstart Guide (`quickstart.md`)

Runnable validation scenarios:
- Prerequisites: Flutter SDK, Android device/emulator, backend URL
- Setup: `flutter pub get`, config `.env` (API_URL)
- Run: `flutter run --flavor dev`
- Test commands: `flutter test`, `flutter test integration_test/`
- Expected outcomes per user scenario (ESC-01 to ESC-10)

---

*Re-evaluate Constitution Check after Phase 1 design.*