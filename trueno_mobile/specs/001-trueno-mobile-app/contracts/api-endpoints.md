# API Endpoints Contract: Trueno Mobile ↔ FastAPI Backend

**Fecha**: 2026-12-30
**Feature**: specs/001-trueno-mobile-app
**Base URL**: `{API_BASE_URL}` (configurable en settings, ej: `https://trueno.uy/api`)

**Autenticación**: Bearer Token (JWT) en header `Authorization: Bearer <token>`
**Content-Type**: `application/json` (salvo upload multipart)
**Códigos HTTP**: 200 OK, 201 Created, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 500 Server Error

---

## Autenticación (`/auth`)

### POST `/auth/login`
**Login usuario/contraseña → JWT + datos usuario**

**Request**:
```json
{
  "username": "string (min 1, max 60, normalizado lowercase)",
  "password": "string (min 1, max 128)"
}
```

**Response 200**:
```json
{
  "access_token": "string (JWT)",
  "token_type": "bearer",
  "usuario": {
    "id": "int",
    "username": "string",
    "nombre": "string",
    "telefono": "string|null",
    "telegram_chat_id": "string|null",
    "rol": "vendedor|admin",
    "activo": "bool",
    "verificado": "bool",
    "fecha_creacion": "datetime"
  }
}
```

**Errores**: 401 "Usuario o contraseña incorrectos", 400 validación

---

### GET `/auth/me`
**Obtener usuario actual (valida token)**

**Headers**: `Authorization: Bearer <token>`

**Response 200**: (mismo objeto `usuario` de login)

**Errores**: 401 token inválido/expirado

---

## Productos (`/productos`)

### GET `/productos/`
**Listar productos con filtros y paginación**

**Query Params**:
| Param | Tipo | Default | Descripción |
|-------|------|---------|-------------|
| skip | int | 0 | Offset |
| limit | int | 100 | Límite (1-500) |
| buscar | string | null | Búsqueda nombre/código/categoría |
| solo_activos | bool | true | Solo `activo=true` |
| categoria | string | null | Filtro categoría exacta |
| solo_con_imagen | bool | false | Solo con `imagen_url` |

**Response 200**:
```json
[
  {
    "id": "int",
    "codigo": "string",
    "nombre": "string",
    "descripcion": "string|null",
    "categoria": "string|null",
    "imagen_url": "string|null",
    "precio1": "float",
    "precio2": "float|null",
    "precio3": "float|null",
    "precio4": "float|null",
    "stock": "int",
    "stock_bodega": "int",
    "stock_minimo": "int",
    "ventas_sin_stock": "int",
    "ubicacion": "tienda|bodega",
    "activo": "bool",
    "alternativa_ids": "int[]",
    "fecha_creacion": "datetime",
    "fecha_edicion": "datetime"
  }
]
```

---

### GET `/productos/categorias`
**Listar categorías disponibles**

**Query**: `solo_activos` (bool, default true)

**Response 200**: `["string", ...]`

---

### GET `/productos/codigo/{codigo}`
**Buscar producto por código (escáner)**

**Path**: `codigo` (string, exacto)

**Response 200**: Producto (mismo schema listar)

**Errores**: 404 "Producto no encontrado"

---

### GET `/productos/{producto_id}`
**Obtener producto por ID**

**Response 200**: Producto completo

**Errores**: 404

---

### POST `/productos/`
**Crear producto**

**Request**:
```json
{
  "codigo": "string (1-50, único)",
  "nombre": "string (1-150)",
  "descripcion": "string|null",
  "categoria": "string|null (1-80)",
  "imagen_url": "string|null",
  "precio1": "float (>0)",
  "precio2": "float|null (>0)",
  "precio3": "float|null (>0)",
  "precio4": "float|null (>0)",
  "stock_inicial": "int (>=0, default 0)",
  "stock_bodega_inicial": "int (>=0, default 0)",
  "stock_minimo": "int (>=0, default 5)",
  "ubicacion": "tienda|bodega (default tienda)",
  "alternativa_ids": "int[] (default [])"
}
```

**Response 201**: Producto creado

**Errores**: 400 (código duplicado, validación)

---

### PUT `/productos/{producto_id}`
**Actualizar producto (campos opcionales)**

**Request** (todos opcionales):
```json
{
  "codigo": "string|null",
  "nombre": "string|null",
  "descripcion": "string|null",
  "categoria": "string|null",
  "imagen_url": "string|null",
  "precio1": "float|null",
  "precio2": "float|null",
  "precio3": "float|null",
  "precio4": "float|null",
  "stock_minimo": "int|null",
  "stock_bodega": "int|null",
  "ubicacion": "string|null",
  "alternativa_ids": "int[]|null"
}
```

**Response 200**: `{ "mensaje": "string", "producto": Producto }`

---

### DELETE `/productos/{producto_id}`
**Descontinuar (soft delete)**

**Response 200**: `{ "mensaje": "Producto descontinuado correctamente" }`

---

### POST `/productos/{producto_id}/reactivar`
**Reactivar descontinuado**

**Response 200**: `{ "mensaje": "Producto reactivado correctamente" }`

---

### POST `/productos/{producto_id}/ingresar-stock`
**Registrar ingreso mercadería**

**Query Params**:
| Param | Tipo | Req | Descripción |
|-------|------|-----|-------------|
| cantidad | int | ✅ | > 0 |
| motivo | string | ✅ | `compra|devolucion|correccion` |
| ubicacion | string | ✅ | `tienda|bodega` |

**Headers**: `Authorization` (requiere user)

**Response 200**: `{ "mensaje": "Stock ingresado correctamente", "stock_actual": int, "stock_bodega_actual": int }`

---

### POST `/productos/{producto_id}/ajustar-stock`
**Ajuste manual stock (conteo físico)**

**Query Params**:
| Param | Tipo | Req | Descripción |
|-------|------|-----|-------------|
| nuevo_stock | int | ✅ | ≥ 0 |
| ubicacion | string | ✅ | `tienda|bodega` |

**Headers**: `Authorization`

**Response 200**: `{ "mensaje": "Stock ajustado", "stock_anterior": int, "stock_nuevo": int }`

---

### POST `/productos/{producto_id}/mover-bodega-tienda`
**Traslado bodega → tienda**

**Query**: `cantidad` (int > 0)

**Headers**: `Authorization`

**Response 200**: `{ "mensaje": "Stock trasladado", "stock_tienda": int, "stock_bodega": int }`

---

### GET `/productos/{producto_id}/alternativas`
**Listar productos alternativos**

**Response 200**: `Producto[]`

---

### PUT `/productos/{producto_id}/alternativas`
**Reemplazar lista alternativas**

**Request**: `{ "alternativa_ids": [int, ...] }`

**Response 200**: `Producto[]`

---

### GET `/productos/{producto_id}/historial`
**Historial movimientos inventario**

**Response 200**:
```json
{
  "movimientos": [
    {
      "id": "int",
      "producto_id": "int",
      "nombre_producto": "string",
      "codigo_producto": "string",
      "tipo": "ingreso|salida|ajuste|traslado",
      "motivo": "string",
      "cantidad": "int",
      "referencia_id": "int|null",
      "usuario_nombre": "string|null",
      "fecha": "datetime"
    }
  ]
}
```

---

### POST `/productos/upload-imagen`
**Subir imagen (multipart/form-data)**

**Form Data**: `archivo` (file, max 5MB, image/jpeg|png|webp)

**Response 200**: `{ "mensaje": "Imagen subida correctamente", "url": "string" }`

**Errores**: 400 formato/tamaño, 501 storage no configurado

---

## Ventas (`/ventas`)

### POST `/ventas/abrir`
**Crear venta abierta**

**Headers**: `Authorization`

**Response 200**:
```json
{
  "mensaje": "Venta abierta. Ahora agrega productos y ciérrala.",
  "venta_id": "int",
  "estado": "abierta",
  "usuario_nombre": "string"
}
```

---

### GET `/ventas/{venta_id}`
**Obtener venta con items**

**Response 200**: Venta completa con items

---

### POST `/ventas/{venta_id}/productos`
**Agregar producto a venta abierta**

**Request**:
```json
{
  "producto_id": "int",
  "cantidad": "int (>0)",
  "precio_unitario": "float (>0)"
}
```

**Response 200**:
```json
{
  "mensaje": "Producto agregado a la venta",
  "venta_id": "int",
  "producto_id": "int",
  "cantidad": "int",
  "precio_unitario": "float",
  "subtotal": "float"
}
```

**Errores**: 400 (venta no abierta, stock insuficiente si tipo con_stock)

---

### POST `/ventas/{venta_id}/cerrar`
**Cerrar venta (descuenta stock, genera recibo)**

**Request**:
```json
{ "metodo_pago": "efectivo|qr" }
```

**Response 200**:
```json
{
  "mensaje": "Venta cerrada exitosamente",
  "venta": {
    "id": "int",
    "total": "float",
    "tipo": "con_stock|sin_stock",
    "metodo_pago": "efectivo|qr",
    "estado": "completa",
    "fecha": "datetime"
  },
  "recibo": {
    "id": "int",
    "codigo_qr": "string",
    "fecha_impresion": "datetime"
  }
}
```

**Alertas**: Si `tipo=sin_stock` → dispara notificación Telegram (backend)

---

### DELETE `/ventas/{venta_id}/productos/{producto_id}`
**Eliminar item de venta abierta**

**Response 200**: `{ "mensaje": "Producto eliminado de la venta" }`

---

### POST `/ventas/{venta_id}/anular`
**Anular venta completa (devuelve stock)**

**Response 200**: `{ "mensaje": "Venta anulada, stock devuelto" }`

---

### GET `/ventas/`
**Listar ventas (historial)**

**Query**: `skip`, `limit`, `fecha_desde`, `fecha_hasta` (date)

**Response 200**: `Venta[]` (resumen)

---

## Devoluciones (`/devoluciones`)

### POST `/devoluciones/{venta_id}/productos`
**Devolver producto de venta completada**

**Request**:
```json
{ "producto_id": "int", "cantidad": "int (>0)" }
```

**Response 200**: DevolucionResponse (stock devuelto, venta ajustada)

---

## Alertas (`/alertas`)

### GET `/alertas/stock-bajo`
**Productos con stock ≤ mínimo**

**Response 200**:
```json
{
  "total": "int",
  "productos": [{ "id", "codigo", "nombre", "stock", "stock_minimo" }]
}
```

---

### GET `/alertas/ventas-sin-stock`
**Productos con ventas_sin_stock > 0**

**Response 200**:
```json
{
  "total": "int",
  "productos": [{ "id", "codigo", "nombre", "ventas_sin_stock" }]
}
```

---

### GET `/alertas/productos-por-reponer`
**Vista unificada: stock bajo + ventas sin stock**

**Response 200**:
```json
{
  "total": "int",
  "productos": [
    {
      "id": "int",
      "codigo": "string",
      "nombre": "string",
      "stock": "int",
      "stock_minimo": "int",
      "ventas_sin_stock": "int",
      "prioridad": "alta|media|baja",
      "necesita_reponer": "bool"
    }
  ]
}
```

---

## Caja (`/caja`)

### GET `/caja/estado`
**Estado turno actual**

**Response 200**:
```json
{
  "abierta": "bool",
  "turno": {
    "id": "int",
    "fecha_apertura": "datetime",
    "monto_inicial": "float",
    "ingresos_efectivo": "float",
    "ingresos_qr": "float",
    "retiros_efectivo": "float",
    "total_esperado_caja": "float"
  } | null
}
```

---

### POST `/caja/abrir`
**Abrir turno**

**Request**: `{ "monto_inicial": "float (>=0)" }`

**Response 200**: Turno creado

**Errores**: 400 "Ya hay un turno abierto"

---

### POST `/caja/cerrar`
**Cerrar turno (dispara backup backend)**

**Response 200**: `{ "mensaje": "Caja cerrada correctamente. Backup iniciado.", "turno_id": int }`

**Errores**: 400 "No hay turno abierto"

---

### POST `/caja/retiros`
**Registrar retiro efectivo**

**Request**:
```json
{
  "monto": "float (>0)",
  "categoria": "personal|casa|tienda|otro",
  "motivo": "string (2-200)"
}
```

**Headers**: `Authorization`

**Response 201**: Retiro creado con id, fecha, usuario

---

### GET `/caja/retiros`
**Listar retiros (cuadre mensual)**

**Query**: `fecha_desde`, `fecha_hasta` (date), `solo_turno_actual` (bool)

**Response 200**:
```json
{
  "total_retiros": "float",
  "cantidad": "int",
  "retiros": [
    { "id", "turno_id", "categoria", "monto", "motivo", "usuario_nombre", "fecha" }
  ]
}
```

---

## Reportes (`/reportes`)

### GET `/reportes/dashboard`
**Resumen general (KPIs)**

**Response 200**:
```json
{
  "hoy": { "total": "float", "ventas": "int" },
  "ultima_semana": { "total": "float", "ventas": "int" },
  "ultimo_mes": { "total": "float", "ventas": "int", "promedio_diario": "float" },
  "alertas": {
    "productos_stock_bajo": "int",
    "productos_ventas_sin_stock": "int"
  }
}
```

---

### GET `/reportes/ventas-diarias?fecha=YYYY-MM-DD`
**Ventas de un día**

---

### GET `/reportes/productos-mas-vendidos?fecha_inicio=...&fecha_fin=...`
**Top productos rango**

---

### GET `/reportes/mensual?year=2026&month=12`
**Reporte mensual consolidado**

---

### GET `/reportes/por-metodo-pago`
**Ventas por método (histórico)**

---

### GET `/reportes/exportar/ventas-xlsx?fecha_desde=...&fecha_hasta=...`
**Exportar Excel (binary)**

---

## Sistema (`/sistema`)

### POST `/sistema/backup`
**Disparar backup manual (async)**

**Response 200**: `{ "mensaje": "Proceso de backup iniciado..." }`

---

## Configuración (`/configuracion`)

### GET `/configuracion/`
**Listar todas las configuraciones**

### GET `/configuracion/{clave}`
**Obtener valor**

### PUT `/configuracion/{clave}`
**Actualizar valor**

### POST `/configuracion/inicializar-telegram`
**Crear configs Telegram base**

---

## Códigos de Error Comunes

| Código | Significado | Acción App |
|--------|-------------|------------|
| 401 | Token inválido/expirado | Interceptor → silent reauth (biométrico) → si falla → logout |
| 403 | Sin permisos (admin required) | Mostrar "No autorizado", no navegar |
| 404 | Recurso no encontrado | Mostrar "No encontrado" contextual |
| 400 | Validación fallida | Mostrar `detail` del backend en toast/form |
| 500/503 | Error servidor | Mostrar "Error del servidor", reintentar |

---

## Versionado API

- Actual: v1 (sin prefijo en URL)
- Cambios breaking: nuevo endpoint `/v2/...` o header `Accept-Version`
- App debe validar `apiBaseUrl` al inicio y mostrar error si incompatible