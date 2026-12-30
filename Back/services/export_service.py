from __future__ import annotations

from datetime import date, datetime
from io import BytesIO
from typing import Optional

from sqlalchemy import desc
from sqlalchemy.orm import Session

from models.movimiento import MovimientoInventario, TipoMovimientoEnum
from models.producto import Producto
from models.venta import Venta


def _enum_str(value) -> str:
    return value.value if hasattr(value, "value") else str(value or "")


def _fmt_dt(value) -> str:
    if not value:
        return ""
    if isinstance(value, datetime):
        return value.strftime("%Y-%m-%d %H:%M")
    return str(value)


def _auto_fit_columns(ws, min_width: int = 10, max_width: int = 44):
    for col_cells in ws.columns:
        max_len = 0
        col_letter = col_cells[0].column_letter
        for cell in col_cells:
            val = "" if cell.value is None else str(cell.value)
            if val.startswith("="):
                continue
            max_len = max(max_len, len(val))
        ws.column_dimensions[col_letter].width = max(min_width, min(max_width, max_len + 3))


def _style_header(ws, row_idx: int = 1):
    from openpyxl.styles import Alignment, Font, PatternFill

    fill = PatternFill(start_color="0C120D", end_color="0C120D", fill_type="solid")
    font = Font(color="6BF25E", bold=True, size=11)
    for cell in ws[row_idx]:
        cell.fill = fill
        cell.font = font
        cell.alignment = Alignment(horizontal="center", vertical="center")
    ws.row_dimensions[row_idx].height = 24


def generar_excel_ventas(
    db: Session,
    fecha_desde: Optional[date] = None,
    fecha_hasta: Optional[date] = None,
) -> bytes:
    """Genera un archivo .xlsx con hojas de Ventas y Resumen usando fórmulas SUM."""
    try:
        from openpyxl import Workbook
        from openpyxl.styles import Font
    except ImportError as exc:
        raise RuntimeError(
            "Falta instalar 'openpyxl'. Ejecuta: uv pip install --python .venv/bin/python openpyxl"
        ) from exc

    q = db.query(Venta)
    if fecha_desde:
        q = q.filter(Venta.fecha >= datetime.combine(fecha_desde, datetime.min.time()))
    if fecha_hasta:
        q = q.filter(Venta.fecha <= datetime.combine(fecha_hasta, datetime.max.time()))
    ventas = q.order_by(desc(Venta.fecha)).all()

    wb = Workbook()
    ws = wb.active
    ws.title = "Ventas"

    headers = ["ID", "Fecha", "Método de Pago", "Tipo", "Estado", "Total (Bs)"]
    ws.append(headers)
    _style_header(ws, 1)

    for v in ventas:
        ws.append([
            v.id,
            _fmt_dt(v.fecha),
            _enum_str(v.metodo_pago).upper(),
            _enum_str(v.tipo),
            _enum_str(v.estado),
            round(float(v.total or 0), 2),
        ])

    last_data_row = ws.max_row
    if last_data_row >= 2:
        total_row = last_data_row + 1
        ws.cell(row=total_row, column=5, value="TOTAL").font = Font(bold=True)
        total_cell = ws.cell(row=total_row, column=6, value=f"=SUM(F2:F{last_data_row})")
        total_cell.font = Font(bold=True)
        total_cell.number_format = '#,##0.00'
        ws.auto_filter.ref = f"A1:F{last_data_row}"

    for row in range(2, last_data_row + 1):
        ws.cell(row=row, column=6).number_format = '#,##0.00'

    ws.freeze_panes = "A2"
    _auto_fit_columns(ws)

    # Hoja Resumen
    ws_res = wb.create_sheet("Resumen")
    ws_res.append(["Indicador", "Valor"])
    _style_header(ws_res, 1)

    efectivo = sum(float(v.total or 0) for v in ventas if _enum_str(v.metodo_pago).lower() == "efectivo")
    qr = sum(float(v.total or 0) for v in ventas if _enum_str(v.metodo_pago).lower() == "qr")
    total_general = sum(float(v.total or 0) for v in ventas)
    rango = f"{fecha_desde or 'Inicio'} a {fecha_hasta or 'Hoy'}"

    resumen_rows = [
        ("Rango", rango),
        ("Cantidad de ventas", len(ventas)),
        ("Total Efectivo (Bs)", round(efectivo, 2)),
        ("Total QR (Bs)", round(qr, 2)),
        ("Total General (Bs)", round(total_general, 2)),
        ("Generado el", datetime.now().strftime("%Y-%m-%d %H:%M")),
    ]
    for k, val in resumen_rows:
        ws_res.append([k, val])
        if isinstance(val, float):
            ws_res.cell(row=ws_res.max_row, column=2).number_format = '#,##0.00'

    ws_res.freeze_panes = "A2"
    _auto_fit_columns(ws_res)

    buf = BytesIO()
    wb.save(buf)
    return buf.getvalue()


def generar_excel_movimientos(
    db: Session,
    tipo: Optional[str] = None,
    buscar: Optional[str] = None,
    fecha_desde: Optional[date] = None,
    fecha_hasta: Optional[date] = None,
) -> bytes:
    """Genera un archivo .xlsx con hojas de Movimientos y Resumen."""
    try:
        from openpyxl import Workbook
        from openpyxl.styles import Font
    except ImportError as exc:
        raise RuntimeError(
            "Falta instalar 'openpyxl'. Ejecuta: uv pip install --python .venv/bin/python openpyxl"
        ) from exc

    q = db.query(MovimientoInventario).join(
        Producto, MovimientoInventario.producto_id == Producto.id
    )
    if tipo:
        try:
            q = q.filter(MovimientoInventario.tipo == TipoMovimientoEnum(tipo))
        except ValueError:
            pass
    if buscar:
        q = q.filter(
            Producto.nombre.ilike(f"%{buscar}%") |
            Producto.codigo.ilike(f"%{buscar}%")
        )
    if fecha_desde:
        q = q.filter(MovimientoInventario.fecha >= datetime.combine(fecha_desde, datetime.min.time()))
    if fecha_hasta:
        q = q.filter(MovimientoInventario.fecha <= datetime.combine(fecha_hasta, datetime.max.time()))

    movimientos = q.order_by(desc(MovimientoInventario.fecha)).all()

    wb = Workbook()
    ws = wb.active
    ws.title = "Movimientos"

    headers = ["ID", "Fecha", "Código", "Producto", "Tipo", "Motivo", "Cantidad", "Ref."]
    ws.append(headers)
    _style_header(ws, 1)

    for m in movimientos:
        ws.append([
            m.id,
            _fmt_dt(m.fecha),
            m.producto.codigo,
            m.producto.nombre,
            _enum_str(m.tipo),
            _enum_str(m.motivo),
            int(m.cantidad or 0),
            m.referencia_id or "",
        ])

    last_data_row = ws.max_row
    if last_data_row >= 2:
        total_row = last_data_row + 1
        ws.cell(row=total_row, column=6, value="TOTAL UNDS").font = Font(bold=True)
        total_cell = ws.cell(row=total_row, column=7, value=f"=SUM(G2:G{last_data_row})")
        total_cell.font = Font(bold=True)
        ws.auto_filter.ref = f"A1:H{last_data_row}"

    ws.freeze_panes = "A2"
    _auto_fit_columns(ws)

    ws_res = wb.create_sheet("Resumen")
    ws_res.append(["Indicador", "Valor"])
    _style_header(ws_res, 1)

    ingresos = sum(int(m.cantidad or 0) for m in movimientos if _enum_str(m.tipo) == "ingreso")
    salidas = sum(int(m.cantidad or 0) for m in movimientos if _enum_str(m.tipo) == "salida")
    ajustes = sum(1 for m in movimientos if _enum_str(m.tipo) == "ajuste")
    for k, val in [
        ("Rango", f"{fecha_desde or 'Inicio'} a {fecha_hasta or 'Hoy'}"),
        ("Total registros", len(movimientos)),
        ("Unidades ingresadas", ingresos),
        ("Unidades salidas", salidas),
        ("Cantidad de ajustes", ajustes),
        ("Generado el", datetime.now().strftime("%Y-%m-%d %H:%M")),
    ]:
        ws_res.append([k, val])

    ws_res.freeze_panes = "A2"
    _auto_fit_columns(ws_res)

    buf = BytesIO()
    wb.save(buf)
    return buf.getvalue()


def generar_respaldo_json(db: Session) -> dict:
    """Exporta un respaldo técnico JSON con productos, ventas y movimientos."""
    productos = db.query(Producto).order_by(Producto.id).all()
    ventas = db.query(Venta).order_by(desc(Venta.fecha)).all()
    movimientos = db.query(MovimientoInventario).order_by(desc(MovimientoInventario.fecha)).all()

    return {
        "generado_el": datetime.now().isoformat(),
        "sistema": "Trueno Motors Uyuni",
        "productos": [
            {
                "id": p.id,
                "codigo": p.codigo,
                "nombre": p.nombre,
                "categoria": p.categoria,
                "precio1": p.precio1,
                "precio2": p.precio2,
                "precio3": p.precio3,
                "precio4": p.precio4,
                "stock": p.stock,
                "stock_bodega": p.stock_bodega,
                "stock_minimo": p.stock_minimo,
                "activo": p.activo,
                "imagen_url": p.imagen_url,
                "alternativa_ids": [a.id for a in (p.alternativas or [])],
            }
            for p in productos
        ],
        "ventas": [
            {
                "id": v.id,
                "fecha": _fmt_dt(v.fecha),
                "total": v.total,
                "metodo_pago": _enum_str(v.metodo_pago),
                "tipo": _enum_str(v.tipo),
                "estado": _enum_str(v.estado),
            }
            for v in ventas
        ],
        "movimientos": [
            {
                "id": m.id,
                "producto_id": m.producto_id,
                "tipo": _enum_str(m.tipo),
                "motivo": _enum_str(m.motivo),
                "cantidad": m.cantidad,
                "referencia_id": m.referencia_id,
                "fecha": _fmt_dt(m.fecha),
            }
            for m in movimientos
        ],
    }
