# Data Model: App Móvil Trueno Motors

**Fecha**: 2026-12-30
**Feature**: specs/001-trueno-mobile-app
**Spec**: [spec.md](./spec.md)
**Research**: [research.md](./research.md)

---

## Entidades de Dominio (Domain Entities)

### 1. User (Usuario)
Representa al vendedor autenticado en la app.

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| username | String | ✅ | Nombre de usuario (normalizado lowercase) | 2-60 chars, alfanumérico + _ - . |
| nombre | String | ✅ | Nombre completo | 1-120 chars |
| telefono | String? | ❌ | Teléfono de contacto | Formato boliviano opcional |
| telegramChatId | String? | ❌ | Chat ID para notificaciones Telegram | Numérico |
| rol | UserRole | ✅ | Rol: `vendedor` \| `admin` | Enum |
| activo | bool | ✅ | Usuario habilitado | - |
| verificado | bool | ✅ | Teléfono verificado por Telegram | - |
| fechaCreacion | DateTime | ✅ | Fecha de registro | - |

**Estado**: `activo=true` + `verificado=true` → acceso completo. `activo=false` → bloqueado.

---

### 2. Product (Producto)
Artículo del catálogo (repuestos, accesorios motos).

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| codigo | String | ✅ | Código de barras / SKU único | 1-50 chars, único |
| nombre | String | ✅ | Nombre comercial | 1-150 chars |
| descripcion | String? | ❌ | Compatibilidad, marca, notas | - |
| categoria | String? | ❌ | Categoría (ej: Iluminación, Frenos) | 1-80 chars |
| imagenUrl | String? | ❌ | URL imagen (Cloudflare R2 / local) | URL válida |
| precio1 | double | ✅ | Precio lista 1 (base) | > 0 |
| precio2 | double? | ❌ | Precio lista 2 (mayoreo/distribuidor) | > 0 |
| precio3 | double? | ❌ | Precio lista 3 | > 0 |
| precio4 | double? | ❌ | Precio lista 4 | > 0 |
| stock | int | ✅ | Stock en tienda (disponible venta) | ≥ 0 |
| stockBodega | int | ✅ | Stock en bodega (respaldo) | ≥ 0 |
| stockMinimo | int | ✅ | Mínimo para alerta | ≥ 0 |
| ventasSinStock | int | ✅ | Contador ventas sin stock (deuda) | ≥ 0 |
| ubicacion | ProductLocation | ✅ | `tienda` \| `bodega` | Enum |
| activo | bool | ✅ | Visible en catálogo/POS | - |
| alternativaIds | List<int> | ✅ | IDs productos compatibles | IDs existentes |
| fechaCreacion | DateTime | ✅ | - | - |
| fechaEdicion | DateTime | ✅ | - | - |

**Reglas de Negocio**:
- `stock <= stockMinimo` → alerta "Stock Bajo"
- `ventasSinStock > 0` → alerta "Sin Stock Vendidos"
- `activo=false` → no aparece en POS/búsqueda (pero sí en historial)
- `precio1` siempre requerido; `precio2-4` opcionales
- `alternativaIds` no puede incluir su propio `id`

---

### 3. Sale (Venta)
Transacción de venta completada.

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| total | double | ✅ | Total venta (suma subtotales) | ≥ 0 |
| tipo | SaleType | ✅ | `con_stock` \| `sin_stock` | Enum |
| metodoPago | PaymentMethod | ✅ | `efectivo` \| `qr` | Enum |
| estado | SaleState | ✅ | `abierta` \| `completa` \| `anulada` | Enum |
| fecha | DateTime | ✅ | Timestamp cierre | - |
| usuarioId | int | ✅ | Vendedor que cerró | FK User |
| usuarioNombre | String | ✅ | Nombre vendedor (denormalizado) | - |
| turnoId | int? | ❌ | Turno de caja asociado | FK CashShift |
| items | List<SaleItem> | ✅ | Detalle productos | ≥ 1 item |

**Estados**:
- `abierta`: creada, items agregándose, sin stock descontado
- `completa`: cerrada, stock descontado, recibo generado
- `anulada`: revertida, stock devuelto

---

### 4. SaleItem (ItemVenta)
Línea de producto dentro de una venta.

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| productoId | int | ✅ | FK Product | > 0 |
| nombre | String | ✅ | Nombre al momento de venta | Denormalizado |
| codigo | String | ✅ | Código al momento de venta | Denormalizado |
| cantidad | int | ✅ | Unidades vendidas | > 0 |
| precioUnitario | double | ✅ | Precio aplicado (P1-P4) | > 0 |
| precioNivel | int | ✅ | Nivel precio usado (1-4) | 1-4 |
| precios | List<double> | ✅ | Todos los precios del producto al momento | Para cambio nivel |
| stock | int? | ❌ | Stock disponible al agregar | ≥ 0 |

**Subtotal**: `cantidad * precioUnitario`

---

### 5. InventoryMovement (MovimientoInventario)
Registro de cualquier cambio de stock (entrada, salida, ajuste, traslado).

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| productoId | int | ✅ | FK Product | > 0 |
| nombreProducto | String | ✅ | Nombre al momento | Denormalizado |
| codigoProducto | String | ✅ | Código al momento | Denormalizado |
| tipo | MovementType | ✅ | `ingreso` \| `salida` \| `ajuste` \| `traslado` | Enum |
| motivo | MovementReason | ✅ | Ver tabla motivos por tipo | Enum |
| cantidad | int | ✅ | Unidades (positivo) | > 0 |
| referenciaId | int? | ❌ | ID venta / ajuste / traslado origen | - |
| usuarioId | int? | ❌ | Usuario que registró | FK User |
| usuarioNombre | String? | ❌ | Nombre usuario | Denormalizado |
| fecha | DateTime | ✅ | Timestamp | - |

**Tipos y Motivos**:
| Tipo | Motivos Válidos |
|------|-----------------|
| `ingreso` | `compra`, `devolucion`, `correccion`, `bodega_a_tienda` |
| `salida` | `venta`, `venta_sin_stock`, `devolucion_cliente` |
| `ajuste` | `conteo_fisico`, `correccion` |
| `traslado` | `bodega_a_tienda`, `tienda_a_bodega` |

---

### 6. CashShift (TurnoCaja)
Turno de caja diario (apertura/cierre).

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| fechaApertura | DateTime | ✅ | Timestamp apertura | - |
| fechaCierre | DateTime? | ❌ | Timestamp cierre (null=abierto) | - |
| montoInicial | double | ✅ | Efectivo base en cajón | ≥ 0 |
| ingresosEfectivo | double | ✅ | Suma ventas efectivo completadas | ≥ 0 (calculado) |
| ingresosQr | double | ✅ | Suma ventas QR completadas | ≥ 0 (calculado) |
| retirosEfectivo | double | ✅ | Suma retiros registrados | ≥ 0 (calculado) |
| totalEsperadoCaja | double | ✅ | `montoInicial + ingresosEfectivo - retirosEfectivo` | Calculado |
| estado | ShiftState | ✅ | `abierto` \| `cerrado` | Enum |

**Regla**: Solo un turno `abierto` a la vez.

---

### 7. CashWithdrawal (MovimientoCaja / Retiro)
Salida de efectivo de la caja (gasto personal, casa, tienda).

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| turnoId | int | ✅ | FK CashShift (abierto) | - |
| categoria | WithdrawalCategory | ✅ | `personal` \| `casa` \| `tienda` \| `otro` | Enum |
| monto | double | ✅ | Monto retirado | > 0 |
| motivo | String | ✅ | Descripción breve | 2-200 chars |
| usuarioId | int | ✅ | FK User | - |
| usuarioNombre | String | ✅ | Denormalizado | - |
| fecha | DateTime | ✅ | Timestamp | - |

---

### 8. StockAlert (AlertaStock)
Producto que requiere atención (stock bajo o ventas sin stock).

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | FK Product | > 0 |
| codigo | String | ✅ | Código producto | - |
| nombre | String | ✅ | Nombre producto | - |
| stock | int | ✅ | Stock actual tienda | ≥ 0 |
| stockMinimo | int | ✅ | Mínimo configurado | ≥ 0 |
| ventasSinStock | int | ✅ | Contador deuda stock | ≥ 0 |
| prioridad | AlertPriority | ✅ | `alta` (stock=0) \| `media` (ventasSinStock>0) \| `baja` (stock<=min) | Enum |
| necesitaReponer | bool | ✅ | `stock <= stockMinimo || ventasSinStock > 0` | Calculado |

---

### 9. Receipt (Recibo)
Comprobante generado al cerrar venta.

| Campo | Tipo | Requerido | Descripción | Validación |
|-------|------|-----------|-------------|------------|
| id | int | ✅ | Identificador único | > 0 |
| codigoQr | String | ✅ | Código único para verificación | Único |
| fechaImpresion | DateTime | ✅ | Timestamp generación | - |
| ventaId | int | ✅ | FK Sale | - |

---

### 10. AppSettings (Configuración App)
Preferencias locales del dispositivo.

| Campo | Tipo | Requerido | Descripción | Default |
|-------|------|-----------|-------------|---------|
| apiBaseUrl | String | ✅ | URL base API (ej: https://api.trueno.uy) | Requerido setup |
| biometricEnabled | bool | ✅ | Biometría habilitada | false |
| pinHash | String? | ❌ | Hash PIN fallback (bcrypt) | null |
| themeMode | ThemeMode | ✅ | `system` \| `light` \| `dark` | `system` |
| languageCode | String | ✅ | `es` \| `en` | `es` |
| lastSyncTimestamp | DateTime? | ❌ | Última sincronización exitosa | null |

---

## Relaciones entre Entidades

```
User (1) ──────< (N) Sale
User (1) ──────< (N) CashWithdrawal
User (1) ──────< (N) InventoryMovement

Product (1) ──────< (N) SaleItem
Product (1) ──────< (N) InventoryMovement
Product (1) ──────< (N) StockAlert
Product (N) ──────< (M) Product (alternativas)

Sale (1) ──────< (N) SaleItem
Sale (1) ──────< (1) Receipt
Sale (N) ──────< (1) CashShift

CashShift (1) ──────< (N) CashWithdrawal
```

---

## Modelos de Datos Locales (Cache Hive)

### ProductCacheEntry
Versión simplificada para cache offline/búsqueda rápida.

| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | int | PK |
| codigo | String | Índice búsqueda |
| nombre | String | Índice búsqueda |
| categoria | String? | Filtro |
| precio1 | double | Display |
| stock | int | Display badge |
| stockBodega | int | Display badge |
| stockMinimo | int | Alerta |
| imagenUrl | String? | Thumbnail |
| activo | bool | Filtro |
| ultimaActualizacion | DateTime | TTL cache |

**TTL**: 24 horas. Refresh automático en pull-to-refresh o login.

### CartPersisted (Carrito Persistido)
Estado del carrito por pestaña (Cliente 1, 2, ...).

| Campo | Tipo | Descripción |
|-------|------|-------------|
| tabId | int | PK (1, 2, 3...) |
| tabNombre | String | "Cliente 1" |
| ventaId | int? | ID venta abierta en backend |
| items | List<CartItemLocal> | Items locales |
| ultimaActualizacion | DateTime | - |

**CartItemLocal**:
| Campo | Tipo | Descripción |
|-------|------|-------------|
| productoId | int | FK |
| nombre | String | Denormalizado |
| codigo | String | Denormalizado |
| cantidad | int | - |
| precioUnitario | double | - |
| precioNivel | int | 1-4 |
| precios | List<double> | Snapshot precios |

---

## Reglas de Validación (Domain Validators)

### ProductValidator
- `codigo`: único, no vacío, max 50
- `nombre`: no vacío, max 150
- `precio1`: > 0
- `precio2-4`: null o > 0
- `stock`, `stockBodega`, `stockMinimo`: ≥ 0
- `ubicacion`: enum válido
- `alternativaIds`: no contiene propio id, todos existen

### SaleValidator
- `items`: ≥ 1
- `metodoPago`: enum válido
- `total`: suma subtotales items (±0.01 redondeo)
- `tipo`: `sin_stock` si algún item `cantidad > stock_disponible_al_cerrar`

### InventoryMovementValidator
- `cantidad`: > 0
- `tipo` + `motivo`: combinación válida (ver tabla)
- `productoId`: existe y `activo=true` (excepto ajuste histórico)

---

## Migración de Esquemas (Versioning)

| Versión | Cambios | Estrategia |
|---------|---------|------------|
| 1 | Esquema inicial | `Hive.migrateBox` + `flutter_secure_storage` keys versionadas |
| 2+ | Campos nuevos opcionales | Default values en `fromJson`; `freezed` `copyWith` |

**Nota**: Backend es fuente de verdad. Cache local se regenera desde API en login/sync.