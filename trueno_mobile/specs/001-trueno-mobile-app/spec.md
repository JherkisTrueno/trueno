# Specificación: App Móvil Trueno Motors

**Versión**: 1.0
**Fecha**: 2026-12-30
**Estado**: Borrador

---

## Resumen Ejecutivo

Desarrollar una aplicación móvil nativa en Flutter para **Trueno Motors** (tienda de repuestos de motos en Uyuni, Bolivia) que permita a los vendedores realizar **ventas en punto de venta (POS)** y **gestión completa de inventario** desde dispositivos Android, utilizando la **cámara para escanear códigos de barras** (EAN-13, UPC, Code 128, Code 39, QR) y autenticación **JWT + biometría persistente** en el dispositivo.

La app consumirá la **API REST existente (FastAPI)** del backend actual, manteniendo paridad funcional con la aplicación web Vue 3 en las áreas de: catálogo de productos, punto de venta, operaciones de stock, alertas y dashboard.

---

## Actores y Permisos

| Actor | Descripción | Permisos en App Móvil |
|-------|-------------|----------------------|
| **Vendedor** | Personal de mostrador/ventas | Login JWT, biometría, POS completo, gestión completa de inventario (ingresar/ajustar/mover stock), consulta stock, ver alertas, ver dashboard resumido. Puede usar tanto la web como la app móvil según disponibilidad. |

> **Nota**: La app móvil es complementaria de la web. Los vendedores pueden usar ambas según tengan el móvil a mano o el equipo de la tienda. Por el momento, todo vendedor puede gestionar todo el inventario desde la app sin restricciones de rol adicionales.

---

## Escenarios de Usuario (User Scenarios)

### ESC-01: Login y Biometría
**Dado** un vendedor con credenciales válidas
**Cuando** abre la app por primera vez
**Entonces** ingresa usuario/contraseña → obtiene JWT → registra biometría (huella/FaceID)
**Y** en aperturas posteriores: biometría desbloquea acceso sin re-ingresar credenciales (token válido)

### ESC-02: Venta Rápida con Escáner
**Dado** vendedor logueado en POS
**Cuando** cliente trae producto → vendedor abre escáner → enfoca código de barras
**Entonces** app busca producto por código → muestra ficha (nombre, precio, stock) → agrega al carrito con 1 tap
**Y** si no hay stock: sugiere alternativas configuradas en web

### ESC-03: Venta con Múltiples Items y Precios
**Dado** carrito con varios productos
**Cuando** vendedor toca un item → selecciona nivel de precio (P1/P2/P3/P4)
**Entonces** subtotal y total se recalculan al instante

### ESC-04: Cobro Efectivo/QR y Ticket
**Dado** carrito confirmado
**Cuando** vendedor elige "Efectivo" → ingresa monto recibido → app calcula vuelto
**O** elige "QR" → muestra código QR de cobro (integración futura)
**Entonces** cierra venta → descuenta stock → genera recibo con código QR → opción imprimir ticket Bluetooth

### ESC-05: Recepción de Mercadería (Ingreso Stock)
**Dado** vendedor en módulo Inventario
**Cuando** llega caja de repuestos → escanea código → ingresa cantidad → elige motivo (compra/devolución/corrección) y ubicación (tienda/bodega)
**Entonces** registra movimiento de entrada → actualiza stock → notifica si supera mínimo

### ESC-06: Ajuste de Inventario (Conteo Físico)
**Dado** vendedor hace conteo cíclico
**Cuando** encuentra discrepancia → escanea producto → ingresa stock real → confirma ajuste
**Entonces** registra movimiento de corrección → actualiza stock tienda/bodega

### ESC-07: Traslado Bodega → Tienda
**Dado** stock en bodega disponible
**Cuando** vendedor necesita reponer mostrador → selecciona producto → cantidad → "Mover a tienda"
**Entonces** descuenta bodega, suma tienda → registra movimiento interno

### ESC-08: Alertas Proactivas
**Dado** app en primer plano o background
**Cuando** hay productos con stock ≤ mínimo O ventas sin stock > 0
**Entonces** notificación local push: "X productos necesitan reposición" → al tocar abre lista filtrada

### ESC-09: Dashboard Resumido en Móvil
**Dado** vendedor abre app
**Cuando** ve pantalla Inicio
**Entonces** ve KPIs: ventas hoy, stock bajo, sin stock, última semana, estado de caja (abierta/cerrada, monto esperado)

### ESC-10: Gestión de Productos (Crear/Editar/Descontinuar)
**Dado** vendedor con permisos (o admin futuro)
**Cuando** necesita dar de alta repuesto nuevo → llena formulario → toma foto con cámara o elige galería
**Entonces** crea producto con código, nombre, categoría, 4 precios, stock inicial, imagen → sincroniza con backend

---

## Requerimientos Funcionales

### RF-01: Autenticación y Sesión
- **RF-01.1**: Login con usuario/contraseña contra `POST /auth/login` → guarda JWT + datos usuario en secure storage
- **RF-01.2**: Registro de biometría (huella/FaceID) tras login exitoso usando `local_auth`
- **RF-01.3**: Desbloqueo por biometría en aperturas posteriores (token válido < 24h)
- **RF-01.4**: Refresh automático de token si expira durante uso (interceptor HTTP)
- **RF-01.5**: Logout manual + borrado de biometría local
- **RF-01.6**: Persistencia de sesión entre reinicios de app (token + biometría habilitada)

### RF-02: Escáner de Códigos de Barras
- **RF-02.1**: Botón "Escanear" accesible desde POS, Inventario, Búsqueda global
- **RF-02.2**: Soporte formatos: EAN-13, UPC-A, Code 128, Code 39, QR Code
- **RF-02.3**: Interfaz: vista cámara full-screen, overlay con área de escaneo, torch toggle, galería opcional
- **RF-02.4**: Retroalimentación háptica/sonido al detectar código válido
- **RF-02.5**: Búsqueda inmediata por código: `GET /productos/codigo/{codigo}` → navega a ficha producto o agrega al carrito según contexto

### RF-03: Catálogo y Búsqueda de Productos
- **RF-03.1**: Lista paginada con pull-to-refresh: `GET /productos/` (filtros: búsqueda texto, categoría, solo activos, stock bajo, con/sin imagen)
- **RF-03.2**: Búsqueda en tiempo real (debounce 300ms) por nombre/código/categoría
- **RF-03.3**: Ficha detalle: imagen, código, nombre, categoría, 4 precios, stock tienda/bodega, mínimo, alternativas, estado
- **RF-03.4**: Acciones desde ficha: editar, ingresar stock, ajustar, mover bodega→tienda, historial, descontinuar/reactivar

### RF-04: Punto de Venta (POS Móvil)
- **RF-04.1**: Pantalla POS con búsqueda superior (texto + icono escáner) + lista resultados
- **RF-04.2**: Carrito lateral/expandible con pestañas "Cliente 1", "Cliente 2"... (persistido localmente)
- **RF-04.3**: Agregar producto: tap en resultado → suma al carrito (si existe, incrementa cantidad)
- **RF-04.4**: Item carrito: cantidad (+/- / input directo), selector nivel precio (P1-P4), eliminar, ver stock
- **RF-04.5**: Si producto sin stock y tiene alternativas → badge "X alternativas" → tap muestra grid sugerencias con stock/precio → tap agrega alternativa
- **RF-04.6**: Total en tiempo real, botón "Confirmar Venta" → modal método pago (Efectivo/QR)
- **RF-04.7**: Efectivo: input monto recibido → cálculo vuelto automático
- **RF-04.8**: Cierre venta: `POST /ventas/abrir` → `POST /ventas/{id}/productos` x items → `POST /ventas/{id}/cerrar` {metodo_pago}
- **RF-04.9**: Resultado: muestra resumen venta + recibo QR → botón "Imprimir Ticket" (Bluetooth térmica)
- **RF-04.10**: Atajos hardware: F2 buscar, F8 cobrar, Escape cancelar (si teclado externo)

### RF-05: Operaciones de Inventario
- **RF-05.1**: **Ingresar Stock**: escanear/buscar producto → cantidad → motivo (compra/devolución/corrección) → ubicación (tienda/bodega) → `POST /productos/{id}/ingresar-stock`
- **RF-05.2**: **Ajustar Stock**: escanear/buscar → stock real contado → ubicación → `POST /productos/{id}/ajustar-stock`
- **RF-05.3**: **Mover Bodega→Tienda**: escanear/buscar → cantidad → `POST /productos/{id}/mover-bodega-tienda`
- **RF-05.4**: **Historial Movimientos**: `GET /productos/{id}/historial` → lista cronológica con tipo, motivo, cantidad, usuario, fecha
- **RF-05.5**: **Crear Producto**: formulario completo (código*, nombre*, categoría, descripción, 4 precios, stock inicial tienda/bodega, mínimo, ubicación, imagen cámara/galería) → `POST /productos/` + upload imagen
- **RF-05.6**: **Editar Producto**: `PUT /productos/{id}` (campos editables: nombre, descripción, categoría, precios, mínimo, imagen, alternativas)
- **RF-05.7**: **Descontinuar/Reactivar**: `DELETE /productos/{id}` / `POST /productos/{id}/reactivar`
- **RF-05.8**: **Alternativas**: gestionar lista de productos compatibles desde ficha producto

### RF-06: Alertas y Notificaciones
- **RF-06.1**: Pantalla "Alertas" con 3 tabs: Stock Bajo, Sin Stock, Por Reponer (agrupa ambos)
- **RF-06.2**: Datos desde: `GET /alertas/stock-bajo`, `/alertas/ventas-sin-stock`, `/alertas/productos-por-reponer`
- **RF-06.3**: Badge en tab/icono con conteo total
- **RF-06.4**: Notificaciones locales push (workmanager/background fetch cada 30 min): verifica alertas → si hay nuevas → notificación "X productos necesitan atención"
- **RF-06.5**: Tap notificación → abre app en pantalla Alertas filtrada

### RF-07: Dashboard / Inicio
- **RF-07.1**: KPIs desde `GET /reportes/dashboard`: ventas hoy (Bs, #), última semana, último mes, promedio diario
- **RF-07.2**: Estado caja: `GET /caja/estado` → muestra abierta/cerrada, monto inicial, ingresos efectivo/QR, retiros, total esperado
- **RF-07.3**: Alertas resumidas: conteo stock bajo + sin stock
- **RF-07.4**: Acciones rápidas: "Abrir Caja", "Nueva Venta", "Escanear Producto", "Ver Alertas"

### RF-08: Caja (Turnos y Retiros)
- **RF-08.1**: Abrir turno: input monto inicial → `POST /caja/abrir`
- **RF-08.2**: Cerrar turno: muestra cuadre (inicial + efectivo - retiros = esperado) → confirmar → `POST /caja/cerrar`
- **RF-08.3**: Registrar retiro: monto, categoría (personal/casa/tienda/otro), motivo → `POST /caja/retiros`
- **RF-08.4**: Listar retiros últimos 30 días: `GET /caja/retiros`

### RF-09: Impresión Ticket (POSTERGADO)
- **RF-09.1**: Postergado hasta contar con impresora térmica Bluetooth en la tienda.
- **RF-09.2**: En fase posterior se agregará soporte ESC/POS vía Bluetooth.
- **RF-09.3**: Mientras tanto, el recibo se muestra en pantalla y puede compartirse por WhatsApp/Email.

### RF-10: Subida de Imágenes
- **RF-10.1**: Desde crear/editar producto: botón "Tomar foto" (cámara) / "Galería"
- **RF-10.2**: Comprimir a max 800px ancho, JPEG 80% calidad
- **RF-10.3**: Subir multipart: `POST /productos/upload-imagen` → recibe URL → setea en formulario

### RF-11: Configuración y Perfil
- **RF-11.1**: Pantalla cuenta: datos usuario, rol, toggle biometría, cerrar sesión
- **RF-11.2**: Configuración app: URL base API (editable solo admin), tema (claro/oscuro/sistema), idioma

---

## Entidades Clave (Data Model)

| Entidad | Campos Principales | Origen |
|---------|-------------------|--------|
| **Usuario** | id, username, nombre, rol, activo, verificado, telegram_chat_id | `GET /auth/me` |
| **Producto** | id, codigo, nombre, descripcion, categoria, imagen_url, precio1-4, stock, stock_bodega, stock_minimo, ventas_sin_stock, ubicacion, activo, alternativa_ids, fecha_creacion | `GET /productos/` |
| **Venta** | id, total, tipo, metodo_pago, estado, fecha, usuario_nombre, items[] | `POST /ventas/*` |
| **ItemVenta** | producto_id, nombre, codigo, cantidad, precio_unitario, precio_nivel, precios[], stock | Carrito local + API |
| **MovimientoInventario** | id, producto_id, nombre_producto, codigo_producto, tipo, motivo, cantidad, referencia_id, usuario_nombre, fecha | `GET /movimientos/` |
| **TurnoCaja** | id, fecha_apertura, monto_inicial, ingresos_efectivo, ingresos_qr, retiros_efectivo, total_esperado_caja, estado | `GET /caja/estado` |
| **RetiroCaja** | id, categoria, monto, motivo, usuario_nombre, fecha | `GET /caja/retiros` |
| **AlertaStock** | id, codigo, nombre, stock, stock_minimo, prioridad, necesita_reponer | `GET /alertas/*` |
| **Recibo** | id, codigo_qr, fecha_impresion | Response cierre venta |

---

## Criterios de Éxito (Success Criteria)

| Métrica | Objetivo | Medición |
|---------|----------|----------|
| **Tiempo login → POS listo** | < 3 segundos (inicio frío), < 1 segundo (biometría) | Cronómetro manual en dispositivo |
| **Escaneo código → ficha producto** | < 1.5 segundos en condiciones normales de luz | Prueba con 20 códigos reales |
| **Venta completa (3 items, efectivo)** | < 60 segundos | Flujo E2E cronometrado |
| **Ingreso stock (escaneo + cantidad)** | < 15 segundos por producto | Prueba recepción 10 items |
| **Sincronización datos (pull-to-refresh)** | < 2 segundos en 4G/WiFi | Red normal Uyuni |
| **Disponibilidad offline** | N/A (MVP solo online) | N/A |
| **Cobertura funcional vs Web** | 100% POS + 90% Inventario + 80% Dashboard | Checklist de paridad |
| **Estabilidad** | 0 crashes / ANR en 1 semana de uso real | Monitoreo de errores en tienda de apps |
| **Tamaño de instalación** | < 50 MB (release) | Herramientas de build nativas |
| **Autonomía batería** | > 8 horas uso continuo (escáner + red) | Prueba en dispositivo real |

---

## Suposiciones y Dependencias

| # | Suposición | Impacto si Falsa |
|---|------------|------------------|
| A1 | Backend FastAPI desplegado en https://trueno-lnln.onrender.com (accesible HTTPS) | App configura esta URL como API base |
| A2 | JWT expira en 24h (config actual) → refresh token no implementado en backend | Re-login necesario cada 24h; biometría no sirve si token expirado |
| A3 | Códigos de barras en productos usan campo `codigo` (único, índice) | Búsqueda por código funciona; si no, falla ESC-02 |
| A4 | Impresoras térmicas Bluetooth usan ESC/POS estándar | Impresión ticket funciona; si no, requiere driver específico |
| A5 | Dispositivos Android objetivo: API 24+ (Android 7.0+) | Cobertura 95%+ dispositivos actuales |
| A6 | Red móvil/WiFi disponible en tienda (no hay modo offline) | Operaciones fallan sin conexión; UX degradada |
| A7 | Backend soporta CORS para origen móvil (capacitor/flutter webview no aplica) | Requests directos OK; si no, necesita proxy |
| A8 | Cloudflare R2 / storage local para imágenes accesible vía URL pública | Subida imágenes funciona; si no, solo URLs externas |

---

## Fuera de Alcance (Out of Scope - MVP)

- Modo offline-first con base de datos local (SQLite/Hive) y sincronización diferida
- App iOS (fase 2 tras validar Android)
- Gestión de usuarios/roles desde app (solo web)
- Reportes avanzados / exportación Excel/PDF (solo web)
- Notificaciones push remotas (FCM/APNs) - solo locales
- Modo kiosco / tablet fija
- Integración POS hardware (lector código barras USB, gaveta dinero, impresora USB) - solo Bluetooth
- Múltiples sucursales / bodegas remotas
- Chat / mensajería interna

---

## Riesgos Identificados

| Riesgo | Probabilidad | Impacto | Mitigación |
|--------|--------------|---------|------------|
| Token JWT expira y no hay refresh endpoint | Alta | Medio | Implementar interceptor que detecta 401 → logout suave → re-login biométrico |
| Cámara no enfoca códigos pequeños/dañados | Media | Alto | UI con zoom, torch, galería fallback; validar en devices reales |
| Impresora Bluetooth no empareja / ESC/POS incompatible | Media | Medio | Lista impresoras testeadas; fallback "compartir ticket por WhatsApp/Email" |
| Latencia red Uyuni alta (>2s) | Media | Medio | Optimistic UI en carrito; skeleton loaders; cache categorías |
| Biometría no disponible en device antiguo | Baja | Bajo | Fallback a PIN de 4 dígitos configurable |
| Conflicto carrito local vs backend (venta abierta en web y móvil) | Baja | Alto | Validar `ventaId` al abrir app; advertir si hay venta pendiente en otro dispositivo |

---

## Notas Adicionales

- **Branding**: Color principal #39E62A (verde Trueno), tipografía del sistema, iconos estándar de la plataforma
- **Navegación**: Barra inferior (4 pestañas: Inicio, Productos, POS, Inventario) + menú lateral (Cuenta, Configuración, Caja, Alertas, Ayuda)
- **Principios de arquitectura**: Separación de capas (datos, dominio, presentación), estado reactivo, cliente HTTP robusto, caché local seguro, autenticación biométrica nativa, escáner de cámara nativo, impresión Bluetooth estándar
- **Testing**: Pruebas unitarias (lógica de negocio), pruebas de interfaz (pantallas clave), pruebas de integración (flujos E2E escaneo→venta)
- **CI/CD**: Pipeline automatizado → build APK → artifact → distribución interna opcional