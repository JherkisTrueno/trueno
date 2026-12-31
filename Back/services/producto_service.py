from sqlalchemy.orm import Session
from sqlalchemy import or_
from models.producto import Producto, UbicacionProducto
from services.inventario_service import ingreso_stock, ajuste_stock
from services.inventario_service import registrar_movimiento
from models.movimiento import TipoMovimientoEnum
from models.movimiento import MotivoMovimientoEnum
import unicodedata
from typing import List, Optional


def _normalizar_texto(texto: Optional[str]) -> str:
    """Elimina acentos/diacríticos y convierte a minúsculas para búsquedas tolerantes."""
    if not texto:
        return ""
    sin_acentos = "".join(
        ch for ch in unicodedata.normalize("NFKD", texto)
        if not unicodedata.combining(ch)
    )
    return sin_acentos.lower().strip()


def _resolver_alternativas(db: Session, producto_id: int | None, alternativa_ids: List[int]):
    ids_limpios = list(dict.fromkeys(
        alt_id for alt_id in alternativa_ids
        if isinstance(alt_id, int) and alt_id != producto_id
    ))
    if not ids_limpios:
        return []
    return db.query(Producto).filter(Producto.id.in_(ids_limpios)).all()


def crear_producto(
    db: Session,
    *,
    codigo: str,
    nombre: str,
    precio1: float,
    codigo_barras: str | None = None,
    precio2: float | None = None,
    precio3: float | None = None,
    precio4: float | None = None,
    stock_inicial: int = 0,
    stock_bodega_inicial: int = 0,
    stock_minimo: int = 5,
    ubicacion: str = "tienda",
    descripcion: str | None = None,
    categoria: str | None = None,
    imagen_url: str | None = None,
    alternativa_ids: Optional[List[int]] = None,
):
    # Validar que el código no exista
    existe = db.query(Producto).filter(Producto.codigo == codigo).first()
    if existe:
        raise Exception(f"Ya existe un producto con el código '{codigo}'")

    if ubicacion not in {"tienda", "bodega"}:
        raise Exception("Ubicación inválida. Usa 'tienda' o 'bodega'")

    ubicacion_enum = UbicacionProducto.TIENDA if ubicacion == "tienda" else UbicacionProducto.BODEGA

    codigo_barras_limpio = (codigo_barras or "").strip() or None
    if codigo_barras_limpio:
        existe_cb = db.query(Producto).filter(Producto.codigo_barras == codigo_barras_limpio).first()
        if existe_cb:
            raise Exception(f"Ya existe un producto con el código de barras '{codigo_barras_limpio}'")

    producto = Producto(
        codigo=codigo,
        codigo_barras=codigo_barras_limpio,
        nombre=nombre,
        descripcion=descripcion,
        categoria=categoria,
        imagen_url=imagen_url,
        precio1=precio1,
        precio2=precio2,
        precio3=precio3,
        precio4=precio4,
        stock=0,  # SIEMPRE empieza en 0
        stock_bodega=stock_bodega_inicial,
        stock_minimo=stock_minimo,
        ubicacion=ubicacion_enum,
        activo=True
    )

    db.add(producto)
    db.flush()  # para obtener producto.id antes del commit

    if alternativa_ids is not None:
        producto.alternativas = _resolver_alternativas(db, producto.id, alternativa_ids)

    if stock_inicial > 0:
        ingreso_stock(
            db,
            producto=producto,
            cantidad=stock_inicial,
            motivo=MotivoMovimientoEnum.stock_inicial
        )

    if stock_bodega_inicial > 0:
        registrar_movimiento(
            db,
            producto_id=producto.id,
            tipo=TipoMovimientoEnum.ingreso,
            motivo=MotivoMovimientoEnum.stock_inicial,
            cantidad=stock_bodega_inicial,
        )

    db.commit()
    db.refresh(producto)
    return producto


def listar_productos(
    db: Session,
    skip: int = 0,
    limit: int = 100,
    buscar: Optional[str] = None,
    solo_activos: bool = True,
    categoria: Optional[str] = None,
    solo_con_imagen: bool = False,
):
    query = db.query(Producto)

    if solo_activos:
        query = query.filter(Producto.activo == True)

    if categoria:
        query = query.filter(Producto.categoria.ilike(categoria.strip()))

    if solo_con_imagen:
        query = query.filter(
            Producto.imagen_url.isnot(None),
            Producto.imagen_url != ""
        )

    if buscar and buscar.strip():
        needle = _normalizar_texto(buscar)
        tokens = [t for t in needle.split() if t]
        # Búsqueda tolerante a acentos y mayúsculas en nombre, código interno, código de barras y categoría
        todos = query.order_by(Producto.nombre).all()
        filtrados = [
            p for p in todos
            if all(
                tok in _normalizar_texto(
                    f"{p.nombre} {p.codigo} {p.codigo_barras or ''} {p.categoria or ''}"
                )
                for tok in tokens
            )
        ]
        return filtrados[skip:skip + limit]

    return query.order_by(Producto.nombre).offset(skip).limit(limit).all()


def listar_categorias(db: Session, solo_activos: bool = True):
    query = db.query(Producto.categoria).filter(
        Producto.categoria.isnot(None),
        Producto.categoria != ""
    )

    if solo_activos:
        query = query.filter(Producto.activo == True)

    rows = query.distinct().order_by(Producto.categoria.asc()).all()
    return [row[0] for row in rows]


def obtener_producto(db: Session, producto_id: int):
    return db.query(Producto).filter(Producto.id == producto_id).first()


def obtener_producto_por_codigo(db: Session, codigo: str):
    valor = (codigo or "").strip()
    if not valor:
        return None
    # Busca primero por código de barras exacto, luego por código interno (sin distinguir mayúsculas)
    producto = db.query(Producto).filter(
        or_(
            Producto.codigo_barras == valor,
            Producto.codigo.ilike(valor),
        )
    ).first()
    return producto


def actualizar_producto(
    db: Session,
    producto_id: int,
    producto_data: dict
):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    # Si se está intentando cambiar el código, validar unicidad
    if "codigo" in producto_data and producto_data["codigo"] != producto.codigo:
        nuevo_codigo = producto_data["codigo"]
        existe = db.query(Producto).filter(Producto.codigo == nuevo_codigo).first()
        if existe:
            raise Exception(f"Ya existe otro producto con el código '{nuevo_codigo}'")

    if "codigo_barras" in producto_data:
        cb_raw = producto_data["codigo_barras"]
        cb_limpio = (cb_raw or "").strip() or None
        if cb_limpio and cb_limpio != producto.codigo_barras:
            existe_cb = db.query(Producto).filter(Producto.codigo_barras == cb_limpio).first()
            if existe_cb:
                raise Exception(f"Ya existe otro producto con el código de barras '{cb_limpio}'")
        producto_data["codigo_barras"] = cb_limpio

    # Convertir ubicacion string a enum si viene en los datos
    if "ubicacion" in producto_data and producto_data["ubicacion"]:
        ubicacion_str = producto_data["ubicacion"]
        if ubicacion_str not in {"tienda", "bodega"}:
            raise Exception("Ubicación inválida. Usa 'tienda' o 'bodega'")
        producto_data["ubicacion"] = (
            UbicacionProducto.TIENDA if ubicacion_str == "tienda"
            else UbicacionProducto.BODEGA
        )

    alternativa_ids = producto_data.pop("alternativa_ids", None)

    for key, value in producto_data.items():
        if value is not None and hasattr(producto, key):
            setattr(producto, key, value)

    if alternativa_ids is not None:
        producto.alternativas = _resolver_alternativas(db, producto.id, alternativa_ids)

    db.commit()
    db.refresh(producto)
    return producto


def obtener_alternativas(db: Session, producto_id: int):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")
    return sorted(
        [alt for alt in producto.alternativas if alt.activo],
        key=lambda p: p.nombre.lower(),
    )


def actualizar_alternativas(db: Session, producto_id: int, alternativa_ids: List[int]):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")
    producto.alternativas = _resolver_alternativas(db, producto.id, alternativa_ids)
    db.commit()
    db.refresh(producto)
    return sorted(
        [alt for alt in producto.alternativas if alt.activo],
        key=lambda p: p.nombre.lower(),
    )


def descontinuar_producto(db: Session, producto_id: int):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    producto.activo = False
    db.commit()
    return {
        "mensaje": f"Producto '{producto.nombre}' descontinuado",
        "producto_id": producto_id
    }


def reactivar_producto(db: Session, producto_id: int):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    producto.activo = True
    db.commit()
    return {
        "mensaje": f"Producto '{producto.nombre}' reactivado",
        "producto_id": producto_id
    }


def obtener_historial(db: Session, producto_id: int):
    from models.movimiento import MovimientoInventario

    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    movimientos = db.query(MovimientoInventario).filter(
        MovimientoInventario.producto_id == producto_id
    ).order_by(MovimientoInventario.fecha.desc()).all()

    return {
        "producto": {
            "id": producto.id,
            "codigo": producto.codigo,
            "nombre": producto.nombre,
            "stock_actual": producto.stock
        },
        "total_movimientos": len(movimientos),
        "movimientos": [
            {
                "id": m.id,
                "tipo": m.tipo.value,
                "motivo": m.motivo.value,
                "cantidad": m.cantidad,
                "fecha": m.fecha,
                "referencia_id": m.referencia_id
            }
            for m in movimientos
        ]
    }


def ingresar_stock_producto(
    db: Session,
    producto_id: int,
    cantidad: int,
    motivo: str = "compra",
    ubicacion: str = "tienda",
):
    """
    Registra el ingreso de mercadería a un producto existente.
    Motivos válidos: 'compra', 'devolucion', 'correccion'
    """
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    if not producto.activo:
        raise Exception("No se puede ingresar stock a un producto descontinuado")

    if cantidad <= 0:
        raise Exception("La cantidad debe ser mayor a 0")

    # Mapear string a enum
    motivos_validos = {
        "compra": MotivoMovimientoEnum.compra,
        "devolucion": MotivoMovimientoEnum.devolucion,
        "correccion": MotivoMovimientoEnum.correccion,
        "bodega_a_tienda": MotivoMovimientoEnum.traslado_bodega_tienda,
    }

    if motivo not in motivos_validos:
        raise Exception(f"Motivo inválido. Usa: {list(motivos_validos.keys())}")

    motivo_enum = motivos_validos[motivo]

    if ubicacion not in {"tienda", "bodega"}:
        raise Exception("Ubicación inválida. Usa 'tienda' o 'bodega'")

    stock_tienda_antes = producto.stock
    stock_bodega_antes = producto.stock_bodega

    if ubicacion == "tienda" and motivo == "bodega_a_tienda":
        if producto.stock_bodega < cantidad:
            raise Exception("Stock insuficiente en bodega para transferir")
        producto.stock_bodega -= cantidad
        producto.stock += cantidad
        registrar_movimiento(
            db,
            producto_id=producto.id,
            tipo=TipoMovimientoEnum.salida,
            motivo=MotivoMovimientoEnum.traslado_bodega_tienda,
            cantidad=cantidad,
        )
        registrar_movimiento(
            db,
            producto_id=producto.id,
            tipo=TipoMovimientoEnum.ingreso,
            motivo=MotivoMovimientoEnum.traslado_bodega_tienda,
            cantidad=cantidad,
        )
    elif ubicacion == "tienda":
        ingreso_stock(
            db,
            producto=producto,
            cantidad=cantidad,
            motivo=motivo_enum
        )
    else:
        producto.stock_bodega += cantidad
        registrar_movimiento(
            db,
            producto_id=producto.id,
            tipo=TipoMovimientoEnum.ingreso,
            motivo=motivo_enum,
            cantidad=cantidad,
        )

    db.commit()
    db.refresh(producto)

    return {
        "mensaje": "Ingreso de stock registrado correctamente",
        "producto_id": producto.id,
        "codigo": producto.codigo,
        "nombre": producto.nombre,
        "ubicacion": ubicacion,
        "motivo": motivo,
        "cantidad_ingresada": cantidad,
        "stock_anterior": stock_tienda_antes if ubicacion == "tienda" else stock_bodega_antes,
        "stock_nuevo": producto.stock if ubicacion == "tienda" else producto.stock_bodega,
        "stock_tienda_anterior": stock_tienda_antes,
        "stock_tienda_nuevo": producto.stock,
        "stock_bodega_anterior": stock_bodega_antes,
        "stock_bodega_nuevo": producto.stock_bodega,
    }


def ajustar_stock_manual(
    db: Session,
    producto_id: int,
    nuevo_stock: int,
    ubicacion: str = "tienda",
):
    """
    Ajuste manual de stock para correcciones de inventario físico.
    Registra el movimiento con motivo 'correccion'.
    """
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    if nuevo_stock < 0:
        raise Exception("El stock no puede ser negativo")

    if ubicacion not in {"tienda", "bodega"}:
        raise Exception("Ubicación inválida. Usa 'tienda' o 'bodega'")

    if ubicacion == "tienda":
        stock_anterior = producto.stock
        ajuste_stock(
            db,
            producto=producto,
            cantidad=nuevo_stock,
            motivo=MotivoMovimientoEnum.correccion
        )
    else:
        stock_anterior = producto.stock_bodega
        producto.stock_bodega = nuevo_stock
        delta = abs(nuevo_stock - stock_anterior)
        if delta > 0:
            registrar_movimiento(
                db,
                producto_id=producto.id,
                tipo=TipoMovimientoEnum.ajuste,
                motivo=MotivoMovimientoEnum.correccion,
                cantidad=delta,
            )

    db.commit()
    db.refresh(producto)

    return {
        "mensaje": "Stock ajustado correctamente",
        "producto_id": producto.id,
        "codigo": producto.codigo,
        "nombre": producto.nombre,
        "ubicacion": ubicacion,
        "stock_anterior": stock_anterior,
        "stock_nuevo": producto.stock if ubicacion == "tienda" else producto.stock_bodega
    }


def mover_stock_bodega_a_tienda(
    db: Session,
    producto_id: int,
    cantidad: int,
):
    producto = obtener_producto(db, producto_id)
    if not producto:
        raise Exception("Producto no encontrado")

    if cantidad <= 0:
        raise Exception("La cantidad debe ser mayor a 0")

    if producto.stock_bodega < cantidad:
        raise Exception("Stock insuficiente en bodega")

    producto.stock_bodega -= cantidad
    producto.stock += cantidad

    registrar_movimiento(
        db,
        producto_id=producto.id,
        tipo=TipoMovimientoEnum.salida,
        motivo=MotivoMovimientoEnum.traslado_bodega_tienda,
        cantidad=cantidad,
    )
    registrar_movimiento(
        db,
        producto_id=producto.id,
        tipo=TipoMovimientoEnum.ingreso,
        motivo=MotivoMovimientoEnum.traslado_bodega_tienda,
        cantidad=cantidad,
    )

    db.commit()
    db.refresh(producto)

    return {
        "mensaje": "Transferencia bodega -> tienda registrada",
        "producto_id": producto.id,
        "codigo": producto.codigo,
        "nombre": producto.nombre,
        "cantidad_transferida": cantidad,
        "stock_tienda": producto.stock,
        "stock_bodega": producto.stock_bodega,
    }
