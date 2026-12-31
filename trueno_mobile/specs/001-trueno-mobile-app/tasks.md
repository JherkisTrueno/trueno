# Tasks: App Móvil Trueno Motors

**Feature**: specs/001-trueno-mobile-app
**Metodología**: Ponytail (slices mínimos verificables) + TDD
**Estado**: ✅ Fases A-F, H, L, M, N completadas | G postergada (sin impresora) | I, J parciales (stubs)
**Última actualización**: 2026-12-30
**Backend**: https://trueno-lnln.onrender.com

---

## Fase A: Setup del Proyecto (bloqueador de todo lo demás)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| A-01 | Crear proyecto Flutter | `flutter create trueno_mobile` (Android solo, API 24+) | `flutter doctor` sin errores críticos; `flutter run` compila en device/emulador | - |
| A-02 | Configurar pubspec.yaml | Dependencias: dio, hive, hive_flutter, flutter_secure_storage, mobile_scanner, local_auth, go_router, image_picker, image, blueprint, flutter_local_notifications, workmanager, intl, provider, mocktail, build_runner, freezed, json_serializable, hive_generator | `flutter pub get` éxito; todas las deps resueltas | A-01 |
| A-03 | Configurar analysis_options.yaml | Lint estricto (flutter_lints + custom rules) | `flutter analyze` = 0 errors, 0 warnings | A-02 |
| A-04 | Configurar AndroidManifest.xml | Permisos: CAMERA, BLUETOOTH, BLUETOOTH_CONNECT, BLUETOOTH_SCAN, INTERNET, WAKE_LOCK, POST_NOTIFICATIONS, USE_BIOMETRIC, USE_FINGERPRINT; features camera.required | App instala en device real sin errores de permiso | A-01 |
| A-05 | Estructura de carpetas core + DI | lib/core/{constants, errors, network, storage, theme, utils, di} + get_it service locator básico | Compila; puede inyectar servicios mock | A-02 |

---

## Fase B: Autenticación (RF-01, ESC-01)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| B-01 | Auth data sources | Remote (Dio POST /auth/login, GET /auth/me) + Local (flutter_secure_storage JWT/user) | Compila; maneja 401/400 | A-05 |
| B-02 | Auth repository + entity | User entity, AuthRepository abstract + impl, LoginUseCase, LogoutUseCase, CheckBiometricUseCase, EnableBiometricUseCase | Tests unitarios pasan (mocktail) | B-01 |
| B-03 | Auth provider (ChangeNotifier) | Estado: isAuthenticated, user, loading, error; login/logout métodos | Cambia estado correctamente | B-02 |
| B-04 | Login page UI | Form usuario/contraseña, botón iniciar sesión, validación campos, toast error | UI renderiza; login exitoso navega a Home | B-03 |
| B-05 | Biometric setup page | local_auth authenticate, guardar flag en secure_storage, fallback PIN | Biometría se registra; desbloqueo funciona | B-03 |
| B-06 | Route guard (go_router redirect) | Si no autenticado → /login; si autenticado → Home | Redirección correcta en ambas direcciones | B-03 |

---

## Fase C: Core HTTP + Storage (bloqueador de features)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| C-01 | Dio client + interceptors | Auth (Bearer), Retry 401 (1 intento silent reauth), Logging (debug), Error mapping (AppFailure tipado) | Requests incluyen token; 401 reintenta una vez | A-05 |
| C-02 | Hive boxes + adapters | products, categories, cart, settings boxes; TypeAdapters para Product, CartItem, etc. | Lectura/escritura funciona; cierra boxes al dispose | A-05 |
| C-03 | Cache service | Guardar/leer productos cache, TTL 24h, limpiar en logout | Cache se invalida tras 24h; logout limpia todo | C-02 |

---

## Fase D: Catálogo de Productos (RF-03, ESC-02 parte)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| D-01 | Product data sources | Remote GET /productos/ (filtros), GET /productos/codigo/{codigo}, GET /productos/categorías | Respuestas mapean a Product entity | C-01 |
| D-02 | Product repository + usecases | ListarProductos, BuscarProductoPorCodigo, ObtenerProducto, ListarCategorías | Tests unitarios pasan | D-01 |
| D-03 | Product provider | Lista productos, búsqueda con debounce, filtros, estado carga/error | Pull-to-refresh recarga; búsqueda debounce 300ms | D-02 |
| D-04 | Product list page UI | Lista con imagen, nombre, código, precio1, stock badge, filtro categoría, pull-to-refresh | Renderiza productos; filtra por categoría | D-03 |
| D-05 | Product detail page UI | Ficha completa: imagen, código, nombre, categoría, 4 precios, stock tienda/bodega, mínimo, alternativas, acciones | Todas las secciones renderizan; alternativas clickeables | D-03 |

---

## Fase E: Escáner de Códigos de Barras (RF-02, ESC-02)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| E-01 | Scanner page UI | mobile_scanner full-screen, overlay área escaneo, torch toggle, galería opcional, haptic feedback | Cámara inicia; detecta EAN-13/UPC/Code128/QR; torch on/off | A-04 |
| E-02 | Scanner service | Parse barcode.rawValue → string; validar formato; devolver código limpio | Retorna código válido; ignora ruido | E-01 |
| E-03 | Botón escáner en POS y Búsqueda global | Icono 📷 accesible desde POS y catálogo | Al tapar abre scanner; resultado navega/agrega | E-01, D-03 |

---

## Fase F: Punto de Venta (RF-04, ESC-02/03/04)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| F-01 | Cart model + local persistence | CartItem local, pestañas (Cliente 1, 2...), Hive persist, ventaId local | Carrito persiste reinicio; pestañas independientes | C-02 |
| F-02 | POS data sources | POST /ventas/abrir, POST /ventas/{id}/productos, POST /ventas/{id}/cerrar | Mapa correcto request/response | C-01 |
| F-03 | POS repository + usecases | AbrirVenta, AgregarProducto, CerrarVenta, EliminarProducto | Tests unitarios pasan | F-02 |
| F-04 | POS provider | Carrito activo, items, total, método pago, estado carga/error | Total se recalcula; agregar/eliminar funciona | F-03 |
| F-05 | POS page UI | Búsqueda superior (texto + escáner), lista resultados, carrito lateral, pestañas | Agregar producto al carrito; ver carrito | D-03, E-03, F-04 |
| F-06 | Payment modal | Efectivo (monto recibido → vuelto) / QR | Vuelto calcula correctamente | F-04 |
| F-07 | Venta completa flujo | Abrir venta → agregar items → cerrar → mostrar resumen + recibo QR | Venta se cierra en backend; stock descontado | F-05, F-06 |
| F-08 | Alternativas en POS | Si producto sin stock → badge alternativas → grid sugerencias → agregar | Alternativas se agregan al carrito | D-03, F-05 |

---

## Fase G: Impresión Ticket Bluetooth (RF-09)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| G-01 | Bluetooth printer service | Descubrir/bondar impresoras ESC/POS, escribir bytes, desconectar | Detecta impresora emparejada; conecta | A-04 |
| G-02 | Ticket generator | ESC/POS comandos: header Trueno Motors, items, total, método, recibo QR, footer, corte | Ticket legible en 58mm | G-01 |
| G-03 | Botón imprimir en venta completada | Detecta impresoras → selecciona → imprime; fallback share WhatsApp/Email | Ticket imprime o se comparte | F-07, G-01, G-02 |

---

## Fase H: Inventario (RF-05, ESC-05/06/07)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| H-01 | Inventory data sources | POST /ingresar-stock, POST /ajustar-stock, POST /mover-bodega-tienda, GET /{id}/historial | Request/response correctos | C-01 |
| H-02 | Inventory repository + usecases | IngresarStock, AjustarStock, MoverBodegaTienda, ObtenerHistorial | Tests unitarios pasan | H-01 |
| H-03 | Inventory provider | Estados de operación, último movimiento, lista historial | Operaciones reflejan en estado | H-02 |
| H-04 | Stock entry page | Escanear/buscar → cantidad → motivo → ubicación → confirmar | Registro exitoso; toast confirmación | H-03, E-03 |
| H-05 | Stock adjustment page | Escanear → stock real contado → ubicación → confirmar | Diff anterior→nuevo mostrado | H-03, E-03 |
| H-06 | Stock transfer page | Escanear → cantidad → mover bodega→tienda | Stocks consistentes (suma invariante) | H-03, E-03 |
| H-07 | Product history page | Lista movimientos cronológica con tipo, motivo, cantidad, usuario, fecha | Orden descendente por fecha | H-03 |
| H-08 | Crear/Editar producto | Formulario completo + imagen cámara/galería + upload | Producto creado/actualizado en backend | D-03, A-04 |
| H-09 | Descontinuar/Reactivar | Botones descontinuar/reactivar con confirmación | Estado activo cambia en lista | D-03 |

---

## Fase I: Alertas y Notificaciones (RF-06, ESC-08)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| I-01 | Alerts data sources | GET /alertas/stock-bajo, /ventas-sin-stock, /productos-por-reponer | Mapea a StockAlert entity | C-01 |
| I-02 | Alerts provider | Listas por tab, conteo total, estado carga | Datos se cargan y filtran | I-01 |
| I-03 | Alerts page UI | 3 tabs (Stock Bajo, Sin Stock, Por Reponer), badge conteo | Cada tab muestra productos correctos | I-02 |
| I-04 | Local notifications service | flutter_local_notifications canales, mostrar notificación, tap → deep link /alerts | Notificación aparece; tap abre app en Alertas | A-04 |
| I-05 | Workmanager background fetch | Cada 30 min verificar alertas → si hay nuevas → notificación | Ejecuta en background (device real) | I-04 |

---

## Fase J: Dashboard y Caja (RF-07/08, ESC-09)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| J-01 | Dashboard data sources | GET /reportes/dashboard, GET /caja/estado | Respuestas mapean a entidades | C-01 |
| J-02 | Dashboard provider | KPIs (ventas hoy/semana/mes), alertas conteo, estado caja | Datos frescos tras pull-to-refresh | J-01 |
| J-03 | Dashboard page UI | KPI cards, estado caja (abierta/cerrada + monto esperado), alertas resumidas, botones rápidos | Todas las secciones renderizan | J-02 |
| J-04 | Cash register data sources | POST /caja/abrir, POST /caja/cerrar, POST /caja/retiros, GET /caja/retiros | Request/response correctos | C-01 |
| J-05 | Cash register page UI | Abrir turno (monto inicial), cerrar turno (cuadre), registrar retiro (monto/categoría/motivo), lista retiros | Operaciones de caja funcionan | J-04 |

---

## Fase K: Configuración y Perfil (RF-11, ESC-01 parte)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| K-01 | Settings data/model | AppSettings (apiBaseUrl, biometricEnabled, pinHash, theme, language) Hive + secure_storage | Guarda y lee configuración | C-02 |
| K-02 | Settings page UI | Datos usuario, rol, toggle biometría, cerrar sesión, URL API, tema | Logout limpia sesión y navega a /login | B-03, C-02 |

---

## Fase L: Imágenes (RF-10)

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| L-01 | Image service | image_picker cámara/galería → compresión 800px/80% JPEG → multipart upload /productos/upload-imagen | Imagen subida; URL retornada | C-01, A-04 |
| L-02 | Botón tomar foto en crear/editar producto | Cámara o galería → preview → setea imagen_url en formulario | Foto aparece en formulario | H-08, L-01 |

---

## Fase M: Testing y Calidad

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| M-01 | Unit tests core + features | Repos, services, validators (≥80% coverage) | `flutter test` 100% pass; coverage ≥80% | Todas las fases A-K |
| M-02 | Widget tests pantallas clave | login, pos, scanner, product_detail, alerts | `flutter test test/widget/` 100% pass | Todas las fases A-K |
| M-03 | Integration tests E2E | login_flow, pos_sale_flow, inventory_stock_flow, biometric_flow | `flutter test integration_test/` 100% pass en device real | Todas las fases A-K |
| M-04 | Análisis estático | `flutter analyze` = 0 errors, 0 warnings | Limpio | Todas las fases A-K |
| M-05 | Build APK release | `flutter build apk --release --split-per-abi` < 50 MB | APK generado e instalable | Todas las fases A-K |

---

## Fase N: CI/CD

| ID | Tarea | Descripción | Criterio de Aceptación | Depende |
|----|-------|-------------|------------------------|---------|
| N-01 | GitHub Actions workflow | analyze → test → build-apk → upload artifact | Pipeline verde en push/PR | M-04, M-05 |

---

## Orden de Ejecución Recomendado (Ponytail)

1. **A-01 a A-05** (Setup base — bloqueador)
2. **C-01 a C-03** (HTTP + Storage — bloqueador de features)
3. **B-01 a B-06** (Auth — primero feature de usuario)
4. **D-01 a D-05** (Catálogo — necesario para POS e inventario)
5. **E-01 a E-03** (Escáner — necesario para POS e inventario)
6. **F-01 a F-08** (POS — feature principal)
7. **H-01 a H-09** (Inventario)
8. **I-01 a I-05** (Alertas)
9. **J-01 a J-05** (Dashboard + Caja)
10. **K-01 a K-02** (Configuración)
11. **L-01 a L-02** (Imágenes)
12. **G-01 a G-03** (Impresión — última, depende de POS completo)
13. **M-01 a M-05** (Testing y calidad)
14. **N-01** (CI/CD)

---

## Slice Actual Recomendado para Iniciar

**A-01**: Crear proyecto Flutter base
- Comando: `flutter create --platforms android --org com.trueno motors trueno_mobile` (desde /home/v4/Trueno)
- Verificar: `flutter doctor` y compilación vacía en device/emulador

¿Quieres que proceda a ejecutar el slice A-01 (crear el proyecto Flutter)?