# Quickstart Validation Guide: Trueno Mobile App

**Fecha**: 2026-12-30
**Feature**: specs/001-trueno-mobile-app
**Spec**: [spec.md](./spec.md)
**Data Model**: [data-model.md](./data-model.md)
**Contracts**: [contracts/api-endpoints.md](./contracts/api-endpoints.md), [contracts/data-schemas.md](./contracts/data-schemas.md)

---

## Prerrequisitos

### Entorno de Desarrollo
- **Flutter SDK**: 3.24+ (stable channel)
- **Dart**: 3.5+
- **Android Studio**: Ladybug+ / VS Code + Flutter extension
- **Android SDK**: API 34, Build Tools 34.0.0
- **Dispositivo**: Android físico (API 24+) **requerido** para cámara, Bluetooth, biometría
- **Backend**: FastAPI corriendo en URL accesible (HTTPS recomendado)

### Configuración Inicial
```bash
# Clonar repo (si aplica)
cd trueno_mobile

# Instalar dependencias
flutter pub get

# Generar código (freezed, json_serializable, hive adapters)
dart run build_runner build --delete-conflicting-outputs

# Verificar análisis estático
flutter analyze
# Debe mostrar: "No issues found"

# Ejecutar tests unitarios
flutter test
# Debe mostrar: "All tests passed!"
```

### Variables de Entorno (`.env` en root)
```env
API_BASE_URL=https://api.trueno.uy/api
# O para desarrollo local:
# API_BASE_URL=http://10.0.2.2:8000/api  (emulador Android → localhost host)
# API_BASE_URL=http://192.168.x.x:8000/api  (device real → IP LAN)
```

---

## Ejecución

### Debug (Hot Reload)
```bash
flutter run --flavor dev --dart-define=API_BASE_URL=https://api.trueno.uy/api
# O desde VS Code/Android Studio: F5 (launch.json configurado)
```

### Release Build (APK)
```bash
flutter build apk --release --split-per-abi
# Output: build/app/outputs/flutter-apk/app-[arm64-v8a|armeabi-v7a]-release.apk
```

### Instalar en Device
```bash
flutter install --release
# O manual: adb install build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## Escenarios de Validación (User Scenarios)

> **Nota**: Cada escenario corresponde a ESC-XX en [spec.md](./spec.md). Ejecutar en orden en device real.

### ✅ ESC-01: Login y Biometría

**Pasos**:
1. Abrir app → pantalla Login
2. Ingresar credenciales válidas (usuario vendedor) → tap "Iniciar sesión"
3. Verificar: navega a Home, token guardado
4. Cerrar app completamente (swipe recent apps)
5. Reabrir app → debe mostrar prompt biométrico (huella/FaceID)
6. Autenticar biometría → navega a Home sin login
7. Logout (Drawer → Cuenta → Cerrar sesión) → vuelve a Login
8. Reabrir → pide credenciales (biometría deshabilitada tras logout)

**Resultado Esperado**:
- Login frío < 3s
- Biometría < 1s
- Token persiste entre reinicios
- Logout limpia secure storage + Hive cache

---

### ✅ ESC-02: Venta Rápida con Escáner

**Pasos**:
1. Login → Home → tap "Nueva Venta" (o tab POS)
2. Tap icono escáner (📷) en barra búsqueda
3. Apuntar cámara a código de barras producto existente (EAN-13)
4. Verificar: haptic feedback + navega a ficha producto / agrega al carrito
5. Si producto sin stock → badge "X alternativas" visible
6. Tap badge → grid sugerencias con stock/precio → tap agrega alternativa

**Resultado Esperado**:
- Escaneo → resultado < 1.5s
- Cámara: torch toggle, zoom pinch, galería fallback
- Carrito actualizado en tiempo real

---

### ✅ ESC-03: Venta Múltiples Items y Precios

**Pasos**:
1. En POS, buscar/agregar 3 productos distintos al carrito
2. En carrito, tap item 1 → selector nivel precio (P1/P2/P3/P4)
3. Cambiar a P2 → verificar subtotal y total recalculan
4. Cambiar cantidad con +/- / input directo → total actualiza
5. Eliminar item → total resta correctamente

**Resultado Esperado**:
- Selector precio muestra solo niveles con precio > 0
- Cálculos precisos (2 decimales, redondeo bancario)

---

### ✅ ESC-04: Cobro Efectivo/QR y Ticket

**Pasos**:
1. Carrito con items → tap "Confirmar Venta"
2. Modal: seleccionar "Efectivo" → input monto recibido (ej: 100)
3. Verificar: vuelto calculado automáticamente (recibido - total)
4. Tap "Confirmar" → API cierra venta → muestra resumen + recibo QR
5. Tap "Imprimir Ticket" → busca impresoras Bluetooth → selecciona → imprime
6. Verificar ticket: header, items, total, método, recibo QR, footer, corte

**Resultado Esperado**:
- Venta completa (3 items, efectivo) < 60s
- Ticket ESC/POS legible en 58mm
- Fallback share si no hay impresora

---

### ✅ ESC-05: Recepción Mercadería (Ingreso Stock)

**Pasos**:
1. Tab Inventario → tap "Ingresar Stock" (o desde ficha producto)
2. Escanear código producto → ingresar cantidad (ej: 10)
3. Seleccionar motivo: "Compra" → ubicación: "Tienda"
4. Confirmar → verificar toast "Stock ingresado" + badge stock actualizado
5. Repetir para 5 productos → pull-to-refresh lista → stocks actualizados

**Resultado Esperado**:
- Ingreso por producto < 15s
- Movimiento registrado en historial

---

### ✅ ESC-06: Ajuste Inventario (Conteo Físico)

**Pasos**:
1. Inventario → "Ajustar Stock"
2. Escanear producto → ingresar stock real contado (ej: 3)
3. Ubicación: "Tienda" → Confirmar
4. Verificar: toast "Stock ajustado" + diff mostrado (anterior → nuevo)
5. Historial muestra movimiento tipo "ajuste" motivo "conteo_fisico"

**Resultado Esperado**:
- Ajuste registra diff correcto
- Stock actualizado en lista y ficha

---

### ✅ ESC-07: Traslado Bodega → Tienda

**Pasos**:
1. Producto con stock en bodega (>0), tienda (0)
2. Inventario → "Mover Bodega a Tienda"
3. Escanear → cantidad (ej: 5) → Confirmar
4. Verificar: bodega -5, tienda +5
5. Historial: tipo "traslado" motivo "bodega_a_tienda"

**Resultado Esperado**:
- Stocks consistentes (suma total invariante)
- Movimiento trazable

---

### ✅ ESC-08: Alertas Proactivas

**Pasos**:
1. Crear producto con stock=0, min=5 (backend o app)
2. Esperar 30 min (workmanager) O tap "Verificar Alertas" manual
3. Notificación local: "X productos necesitan atención"
4. Tap notificación → abre Alertas tab filtrado
5. Tabs: "Stock Bajo" (rojo), "Sin Stock" (naranja), "Por Reponer" (agrupado)
6. Badge en icono tab Alertas con conteo total

**Resultado Esperado**:
- Notificación aparece en background
- Navegación directa a lista filtrada
- Datos consistentes con API

---

### ✅ ESC-09: Dashboard Resumido

**Pasos**:
1. Home (tab Inicio) tras login
2. Verificar KPIs: Ventas Hoy (Bs, #), Última Semana, Último Mes, Promedio
3. Card Caja: estado (abierta/cerrada), monto inicial, ingresos Efectivo/QR, retiros, total esperado
4. Alertas resumidas: conteo stock bajo + sin stock
5. Botones rápidos: "Abrir Caja", "Nueva Venta", "Escanear", "Ver Alertas"

**Resultado Esperado**:
- Datos cargados < 2s (pull-to-refresh)
- Navegación a secciones correspondientes

---

### ✅ ESC-10: Gestión Productos (Crear/Editar/Descontinuar)

**Pasos**:
1. Productos → FAB "Nuevo" → formulario completo
2. Código único, nombre, categoría, 4 precios, stock inicial tienda/bodega, mínimo
3. Imagen: tap "Cámara" → foto → preview → comprimida auto
4. Guardar → aparece en lista con badge "Nuevo"
5. Editar: tap producto → lápiz → cambiar precio → guardar
6. Descontinuar: tap menú → "Descontinuar" → confirmar → badge "Inactivo"
7. Reactivar: filtro "Inactivos" → menú → "Reactivar"

**Resultado Esperado**:
- Crear < 60s (incluyendo foto)
- Imagen subida y URL guardada
- Cambios reflejados en lista y POS 즉시

---

## Tests Automatizados

### Unit Tests
```bash
flutter test test/unit/
# Cobertura objetivo: ≥80%
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
# Abrir coverage/html/index.html
```

### Widget Tests
```bash
flutter test test/widget/
# Pantallas críticas: login, pos, scanner, product_detail, alerts
```

### Integration Tests (Device Real Requerido)
```bash
# Conectar device USB (adb devices)
flutter test integration_test/login_flow_test.dart
flutter test integration_test/pos_sale_flow_test.dart
flutter test integration_test/inventory_stock_flow_test.dart
flutter test integration_test/biometric_flow_test.dart
```

---

## Checklist de Calidad Pre-Release

| Criterio | Comando | Objetivo |
|----------|---------|----------|
| Análisis estático | `flutter analyze` | 0 errors, 0 warnings |
| Tests unitarios | `flutter test test/unit/` | 100% pass |
| Tests widget | `flutter test test/widget/` | 100% pass |
| Cobertura | `flutter test --coverage` | ≥80% lógica negocio |
| Tamaño APK | `flutter build apk --analyze-size` | < 50 MB |
| Permisos Android | `aapt dump badging app.apk` | camera, bluetooth, internet, biometric, notifications |
| Firmado release | `flutter build apk --release` | keystore configurado |

---

## Troubleshooting Común

| Problema | Causa | Solución |
|----------|-------|----------|
| Cámara no abre | Permiso denegado | Settings → Apps → Trueno → Permisos → Cámara: Allow |
| Biometría no aparece | No enrollada en SO | Settings → Security → Fingerprint/Face unlock |
| Bluetooth no encuentra impresora | No emparejada | Settings → Bluetooth → Pair printer first |
| API 401 constante | Token expirado, sin refresh | Verificar interceptor retry; logout → re-login |
| Workmanager no dispara | Battery optimization | Settings → Apps → Trueno → Battery → Unrestricted |
| Imagen no sube | Tamaño > 5MB / formato | Compresión automática 800px/80%; verificar backend storage |

---

## Métricas de Éxito (Validación Final)

| Métrica | Target | Cómo Medir |
|---------|--------|------------|
| Login → POS listo (frío) | < 3s | Cronómetro manual |
| Login → POS listo (biometría) | < 1s | Cronómetro manual |
| Escaneo → ficha | < 1.5s | 20 códigos reales, promedio |
| Venta 3 items efectivo | < 60s | E2E cronometrado |
| Ingreso stock/item | < 15s | 10 items recepción |
| Sync pull-to-refresh | < 2s | Red 4G/WiFi normal |
| Crashes/ANR (1 semana) | 0 | Play Console / Crashlytics |
| APK release size | < 50 MB | `flutter build apk --analyze-size` |
| Batería uso continuo | > 8h | Test real device |

---

## Próximos Pasos

1. **Ejecutar todos los escenarios** en device real (mínimo 2 dispositivos distintos)
2. **Registrar issues** en GitHub con label `mobile-validation`
3. **Iterar fixes** → re-run scenarios afectados
4. **Firmar APK release** con keystore producción
5. **Distribuir a testers** via Firebase App Distribution
6. **Recopilar feedback** vendedores (1 semana uso real)
7. **Go/No-Go** para producción basado en métricas