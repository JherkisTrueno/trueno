# Data Schemas: Trueno Mobile App

**Fecha**: 2026-12-30
**Feature**: specs/001-trueno-mobile-app
**Formato**: JSON Schema (basado en modelos Pydantic backend + Freezed Dart)

---

## Enums Compartidos

### UserRole
```json
{ "type": "string", "enum": ["admin", "vendedor"] }
```

### ProductLocation
```json
{ "type": "string", "enum": ["tienda", "bodega"] }
```

### SaleType
```json
{ "type": "string", "enum": ["con_stock", "sin_stock"] }
```

### PaymentMethod
```json
{ "type": "string", "enum": ["efectivo", "qr"] }
```

### SaleState
```json
{ "type": "string", "enum": ["abierta", "completa", "anulada"] }
```

### ShiftState
```json
{ "type": "string", "enum": ["abierto", "cerrado"] }
```

### MovementType
```json
{ "type": "string", "enum": ["ingreso", "salida", "ajuste", "traslado"] }
```

### MovementReason
```json
{
  "type": "string",
  "enum": [
    "compra", "devolucion", "correccion", "bodega_a_tienda",
    "venta", "venta_sin_stock", "devolucion_cliente",
    "conteo_fisico",
    "tienda_a_bodega"
  ]
}
```

### WithdrawalCategory
```json
{ "type": "string", "enum": ["personal", "casa", "tienda", "otro"] }
```

### AlertPriority
```json
{ "type": "string", "enum": ["alta", "media", "baja"] }
```

### ThemeMode
```json
{ "type": "string", "enum": ["system", "light", "dark"] }
```

---

## Esquemas de Request/Response

### AuthLoginRequest
```json
{
  "type": "object",
  "required": ["username", "password"],
  "properties": {
    "username": { "type": "string", "minLength": 1, "maxLength": 60 },
    "password": { "type": "string", "minLength": 1, "maxLength": 128 }
  }
}
```

### AuthLoginResponse
```json
{
  "type": "object",
  "required": ["access_token", "token_type", "usuario"],
  "properties": {
    "access_token": { "type": "string" },
    "token_type": { "type": "string", "const": "bearer" },
    "usuario": { "$ref": "#/components/schemas/User" }
  }
}
```

### User
```json
{
  "type": "object",
  "required": ["id", "username", "nombre", "rol", "activo", "verificado", "fecha_creacion"],
  "properties": {
    "id": { "type": "integer", "minimum": 1 },
    "username": { "type": "string", "minLength": 2, "maxLength": 60 },
    "nombre": { "type": "string", "minLength": 1, "maxLength": 120 },
    "telefono": { "type": ["string", "null"], "maxLength": 40 },
    "telegram_chat_id": { "type": ["string", "null"], "maxLength": 60 },
    "rol": { "$ref": "#/components/schemas/UserRole" },
    "activo": { "type": "boolean" },
    "verificado": { "type": "boolean" },
    "fecha_creacion": { "type": "string", "format": "date-time" }
  }
}
```

### Product (Response)
```json
{
  "type": "object",
  "required": ["id", "codigo", "nombre", "precio1", "stock", "stock_bodega", "stock_minimo", "ventas_sin_stock", "ubicacion", "activo", "alternativa_ids", "fecha_creacion", "fecha_edicion"],
  "properties": {
    "id": { "type": "integer", "minimum": 1 },
    "codigo": { "type": "string", "minLength": 1, "maxLength": 50 },
    "nombre": { "type": "string", "minLength": 1, "maxLength": 150 },
    "descripcion": { "type": ["string", "null"] },
    "categoria": { "type": ["string", "null"], "maxLength": 80 },
    "imagen_url": { "type": ["string", "null"], "format": "uri" },
    "precio1": { "type": "number", "exclusiveMinimum": 0 },
    "precio2": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio3": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio4": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "stock": { "type": "integer", "minimum": 0 },
    "stock_bodega": { "type": "integer", "minimum": 0 },
    "stock_minimo": { "type": "integer", "minimum": 0 },
    "ventas_sin_stock": { "type": "integer", "minimum": 0 },
    "ubicacion": { "$ref": "#/components/schemas/ProductLocation" },
    "activo": { "type": "boolean" },
    "alternativa_ids": { "type": "array", "items": { "type": "integer" } },
    "fecha_creacion": { "type": "string", "format": "date-time" },
    "fecha_edicion": { "type": "string", "format": "date-time" }
  }
}
```

### ProductCreateRequest
```json
{
  "type": "object",
  "required": ["codigo", "nombre", "precio1"],
  "properties": {
    "codigo": { "type": "string", "minLength": 1, "maxLength": 50 },
    "nombre": { "type": "string", "minLength": 1, "maxLength": 150 },
    "descripcion": { "type": ["string", "null"] },
    "categoria": { "type": ["string", "null"], "maxLength": 80 },
    "imagen_url": { "type": ["string", "null"], "format": "uri" },
    "precio1": { "type": "number", "exclusiveMinimum": 0 },
    "precio2": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio3": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio4": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "stock_inicial": { "type": "integer", "minimum": 0, "default": 0 },
    "stock_bodega_inicial": { "type": "integer", "minimum": 0, "default": 0 },
    "stock_minimo": { "type": "integer", "minimum": 0, "default": 5 },
    "ubicacion": { "$ref": "#/components/schemas/ProductLocation", "default": "tienda" },
    "alternativa_ids": { "type": "array", "items": { "type": "integer" }, "default": [] }
  }
}
```

### ProductUpdateRequest
```json
{
  "type": "object",
  "properties": {
    "codigo": { "type": ["string", "null"], "minLength": 1, "maxLength": 50 },
    "nombre": { "type": ["string", "null"], "minLength": 1, "maxLength": 150 },
    "descripcion": { "type": ["string", "null"] },
    "categoria": { "type": ["string", "null"], "maxLength": 80 },
    "imagen_url": { "type": ["string", "null"], "format": "uri" },
    "precio1": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio2": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio3": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "precio4": { "type": ["number", "null"], "exclusiveMinimum": 0 },
    "stock_minimo": { "type": ["integer", "null"], "minimum": 0 },
    "stock_bodega": { "type": ["integer", "null"], "minimum": 0 },
    "ubicacion": { "type": ["string", "null"], "enum": ["tienda", "bodega"] },
    "alternativa_ids": { "type": ["array", "null"], "items": { "type": "integer" } }
  }
}
```

### ProductListQuery
```json
{
  "type": "object",
  "properties": {
    "skip": { "type": "integer", "minimum": 0, "default": 0 },
    "limit": { "type": "integer", "minimum": 1, "maximum": 500, "default": 100 },
    "buscar": { "type": ["string", "null"] },
    "solo_activos": { "type": "boolean", "default": true },
    "categoria": { "type": ["string", "null"] },
    "solo_con_imagen": { "type": "boolean", "default": false }
  }
}
```

### SaleItem (Request - Agregar a venta)
```json
{
  "type": "object",
  "required": ["producto_id", "cantidad", "precio_unitario"],
  "properties": {
    "producto_id": { "type": "integer", "minimum": 1 },
    "cantidad": { "type": "integer", "minimum": 1 },
    "precio_unitario": { "type": "number", "exclusiveMinimum": 0 }
  }
}
```

### SaleItem (Response - En venta)
```json
{
  "type": "object",
  "required": ["producto_id", "nombre", "codigo", "cantidad", "precio_unitario", "precio_nivel", "precios"],
  "properties": {
    "producto_id": { "type": "integer" },
    "nombre": { "type": "string" },
    "codigo": { "type": "string" },
    "cantidad": { "type": "integer", "minimum": 1 },
    "precio_unitario": { "type": "number" },
    "precio_nivel": { "type": "integer", "minimum": 1, "maximum": 4 },
    "precios": { "type": "array", "items": { "type": "number" } },
    "stock": { "type": ["integer", "null"] }
  }
}
```

### Sale (Response)
```json
{
  "type": "object",
  "required": ["id", "total", "tipo", "metodo_pago", "estado", "fecha", "usuario_id", "usuario_nombre", "items"],
  "properties": {
    "id": { "type": "integer" },
    "total": { "type": "number", "minimum": 0 },
    "tipo": { "$ref": "#/components/schemas/SaleType" },
    "metodo_pago": { "$ref": "#/components/schemas/PaymentMethod" },
    "estado": { "$ref": "#/components/schemas/SaleState" },
    "fecha": { "type": "string", "format": "date-time" },
    "usuario_id": { "type": "integer" },
    "usuario_nombre": { "type": "string" },
    "turno_id": { "type": ["integer", "null"] },
    "items": { "type": "array", "items": { "$ref": "#/components/schemas/SaleItemResponse" } }
  }
}
```

### CloseSaleRequest
```json
{
  "type": "object",
  "required": ["metodo_pago"],
  "properties": {
    "metodo_pago": { "$ref": "#/components/schemas/PaymentMethod" }
  }
}
```

### CloseSaleResponse
```json
{
  "type": "object",
  "required": ["mensaje", "venta", "recibo"],
  "properties": {
    "mensaje": { "type": "string" },
    "venta": {
      "type": "object",
      "required": ["id", "total", "tipo", "metodo_pago", "estado", "fecha"],
      "properties": {
        "id": { "type": "integer" },
        "total": { "type": "number" },
        "tipo": { "$ref": "#/components/schemas/SaleType" },
        "metodo_pago": { "$ref": "#/components/schemas/PaymentMethod" },
        "estado": { "$ref": "#/components/schemas/SaleState" },
        "fecha": { "type": "string", "format": "date-time" }
      }
    },
    "recibo": {
      "type": "object",
      "required": ["id", "codigo_qr", "fecha_impresion"],
      "properties": {
        "id": { "type": "integer" },
        "codigo_qr": { "type": "string" },
        "fecha_impresion": { "type": "string", "format": "date-time" }
      }
    }
  }
}
```

### StockEntryRequest (Query params)
```json
{
  "type": "object",
  "required": ["cantidad", "motivo", "ubicacion"],
  "properties": {
    "cantidad": { "type": "integer", "minimum": 1 },
    "motivo": { "type": "string", "enum": ["compra", "devolucion", "correccion"] },
    "ubicacion": { "$ref": "#/components/schemas/ProductLocation" }
  }
}
```

### StockAdjustRequest (Query params)
```json
{
  "type": "object",
  "required": ["nuevo_stock", "ubicacion"],
  "properties": {
    "nuevo_stock": { "type": "integer", "minimum": 0 },
    "ubicacion": { "$ref": "#/components/schemas/ProductLocation" }
  }
}
```

### StockTransferRequest (Query params)
```json
{
  "type": "object",
  "required": ["cantidad"],
  "properties": {
    "cantidad": { "type": "integer", "minimum": 1 }
  }
}
```

### InventoryMovement (Response)
```json
{
  "type": "object",
  "required": ["id", "producto_id", "nombre_producto", "codigo_producto", "tipo", "motivo", "cantidad", "fecha"],
  "properties": {
    "id": { "type": "integer" },
    "producto_id": { "type": "integer" },
    "nombre_producto": { "type": "string" },
    "codigo_producto": { "type": "string" },
    "tipo": { "$ref": "#/components/schemas/MovementType" },
    "motivo": { "$ref": "#/components/schemas/MovementReason" },
    "cantidad": { "type": "integer", "minimum": 1 },
    "referencia_id": { "type": ["integer", "null"] },
    "usuario_nombre": { "type": ["string", "null"] },
    "fecha": { "type": "string", "format": "date-time" }
  }
}
```

### CashShift (Response)
```json
{
  "type": "object",
  "required": ["id", "fecha_apertura", "monto_inicial", "ingresos_efectivo", "ingresos_qr", "retiros_efectivo", "total_esperado_caja", "estado"],
  "properties": {
    "id": { "type": "integer" },
    "fecha_apertura": { "type": "string", "format": "date-time" },
    "fecha_cierre": { "type": ["string", "null"], "format": "date-time" },
    "monto_inicial": { "type": "number", "minimum": 0 },
    "ingresos_efectivo": { "type": "number", "minimum": 0 },
    "ingresos_qr": { "type": "number", "minimum": 0 },
    "retiros_efectivo": { "type": "number", "minimum": 0 },
    "total_esperado_caja": { "type": "number" },
    "estado": { "$ref": "#/components/schemas/ShiftState" }
  }
}
```

### CashWithdrawalRequest
```json
{
  "type": "object",
  "required": ["monto", "categoria", "motivo"],
  "properties": {
    "monto": { "type": "number", "exclusiveMinimum": 0 },
    "categoria": { "$ref": "#/components/schemas/WithdrawalCategory" },
    "motivo": { "type": "string", "minLength": 2, "maxLength": 200 }
  }
}
```

### CashWithdrawalResponse
```json
{
  "type": "object",
  "required": ["id", "turno_id", "categoria", "monto", "motivo", "usuario_nombre", "fecha"],
  "properties": {
    "id": { "type": "integer" },
    "turno_id": { "type": "integer" },
    "categoria": { "$ref": "#/components/schemas/WithdrawalCategory" },
    "monto": { "type": "number" },
    "motivo": { "type": "string" },
    "usuario_nombre": { "type": "string" },
    "fecha": { "type": "string", "format": "date-time" }
  }
}
```

### StockAlert (Response)
```json
{
  "type": "object",
  "required": ["id", "codigo", "nombre", "stock", "stock_minimo", "ventas_sin_stock", "prioridad", "necesita_reponer"],
  "properties": {
    "id": { "type": "integer" },
    "codigo": { "type": "string" },
    "nombre": { "type": "string" },
    "stock": { "type": "integer", "minimum": 0 },
    "stock_minimo": { "type": "integer", "minimum": 0 },
    "ventas_sin_stock": { "type": "integer", "minimum": 0 },
    "prioridad": { "$ref": "#/components/schemas/AlertPriority" },
    "necesita_reponer": { "type": "boolean" }
  }
}
```

### DashboardResponse
```json
{
  "type": "object",
  "required": ["hoy", "ultima_semana", "ultimo_mes", "alertas"],
  "properties": {
    "hoy": {
      "type": "object",
      "required": ["total", "ventas"],
      "properties": {
        "total": { "type": "number" },
        "ventas": { "type": "integer" }
      }
    },
    "ultima_semana": {
      "type": "object",
      "required": ["total", "ventas"],
      "properties": {
        "total": { "type": "number" },
        "ventas": { "type": "integer" }
      }
    },
    "ultimo_mes": {
      "type": "object",
      "required": ["total", "ventas", "promedio_diario"],
      "properties": {
        "total": { "type": "number" },
        "ventas": { "type": "integer" },
        "promedio_diario": { "type": "number" }
      }
    },
    "alertas": {
      "type": "object",
      "required": ["productos_stock_bajo", "productos_ventas_sin_stock"],
      "properties": {
        "productos_stock_bajo": { "type": "integer" },
        "productos_ventas_sin_stock": { "type": "integer" }
      }
    }
  }
}
```

### ReceiptResponse
```json
{
  "type": "object",
  "required": ["id", "codigo_qr", "fecha_impresion"],
  "properties": {
    "id": { "type": "integer" },
    "codigo_qr": { "type": "string" },
    "fecha_impresion": { "type": "string", "format": "date-time" }
  }
}
```

### ImageUploadResponse
```json
{
  "type": "object",
  "required": ["mensaje", "url"],
  "properties": {
    "mensaje": { "type": "string" },
    "url": { "type": "string", "format": "uri" }
  }
}
```

### ErrorResponse
```json
{
  "type": "object",
  "required": ["detail"],
  "properties": {
    "detail": { "type": "string" },
    "error_code": { "type": ["string", "null"] }
  }
}
```

---

## Modelos Locales (App-only, no API)

### AppSettings (Hive + SecureStorage)
```json
{
  "type": "object",
  "required": ["apiBaseUrl", "biometricEnabled", "themeMode", "languageCode"],
  "properties": {
    "apiBaseUrl": { "type": "string", "format": "uri" },
    "biometricEnabled": { "type": "boolean", "default": false },
    "pinHash": { "type": ["string", "null"] },
    "themeMode": { "$ref": "#/components/schemas/ThemeMode", "default": "system" },
    "languageCode": { "type": "string", "enum": ["es", "en"], "default": "es" },
    "lastSyncTimestamp": { "type": ["string", "null"], "format": "date-time" }
  }
}
```

### ProductCacheEntry (Hive Box: products)
```json
{
  "type": "object",
  "required": ["id", "codigo", "nombre", "precio1", "stock", "stockBodega", "stockMinimo", "activo", "ultimaActualizacion"],
  "properties": {
    "id": { "type": "integer" },
    "codigo": { "type": "string" },
    "nombre": { "type": "string" },
    "categoria": { "type": ["string", "null"] },
    "precio1": { "type": "number" },
    "stock": { "type": "integer" },
    "stockBodega": { "type": "integer" },
    "stockMinimo": { "type": "integer" },
    "imagenUrl": { "type": ["string", "null"] },
    "activo": { "type": "boolean" },
    "ultimaActualizacion": { "type": "string", "format": "date-time" }
  }
}
```

### CartPersisted (Hive Box: cart)
```json
{
  "type": "object",
  "required": ["tabId", "tabNombre", "items", "ultimaActualizacion"],
  "properties": {
    "tabId": { "type": "integer" },
    "tabNombre": { "type": "string" },
    "ventaId": { "type": ["integer", "null"] },
    "items": { "type": "array", "items": { "$ref": "#/components/schemas/CartItemLocal" } },
    "ultimaActualizacion": { "type": "string", "format": "date-time" }
  }
}
```

### CartItemLocal
```json
{
  "type": "object",
  "required": ["productoId", "nombre", "codigo", "cantidad", "precioUnitario", "precioNivel", "precios"],
  "properties": {
    "productoId": { "type": "integer" },
    "nombre": { "type": "string" },
    "codigo": { "type": "string" },
    "cantidad": { "type": "integer", "minimum": 1 },
    "precioUnitario": { "type": "number" },
    "precioNivel": { "type": "integer", "minimum": 1, "maximum": 4 },
    "precios": { "type": "array", "items": { "type": "number" } }
  }
}
```

---

## Validaciones Cross-Field (Backend → App)

| Regla | Endpoint | Validación App |
|-------|----------|----------------|
| Código único | POST/PUT `/productos` | Verificar localmente antes de enviar (cache categorias) |
| Precio1 > 0 | ProductCreate/Update | Input type number, min=0.01 |
| Stock ≥ 0 | Todos stock | Input min=0 |
| Alternativas no incluyen self | PUT `/productos/{id}/alternativas` | Filtrar en UI |
| Solo 1 turno abierto | POST `/caja/abrir` | Verificar `GET /caja/estado` antes |
| Venta abierta para agregar items | POST `/ventas/{id}/productos` | Mantener `ventaId` en carrito local |
| Cerrar venta requiere items | POST `/ventas/{id}/cerrar` | Deshabilitar botón si carrito vacío |

---

## Formato de Fechas

- **API**: ISO 8601 UTC (`2026-12-30T14:30:00Z`)
- **App Display**: Locale `es-BO` (`30/12/2026 14:30`)
- **Parsing**: `DateTime.parse()` → `toLocal()` → formatear con `intl`

---

## Paginación Estándar

```json
{
  "skip": 0,
  "limit": 100,
  "total": 150  // solo en responses que lo incluyen (movimientos, reportes)
}
```

App usa `limit=50` por defecto, `pull-to-refresh` = `skip=0`, `scroll bottom` = `skip+=limit`