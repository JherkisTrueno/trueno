from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import JSONResponse, Response
from sqlalchemy.orm import Session
from datetime import date
from typing import Optional
import json

from database import get_db
from services.export_service import (
    generar_excel_movimientos,
    generar_excel_ventas,
    generar_respaldo_json,
)
from services.reportes_service import (
    reporte_ventas_diarias,
    reporte_productos_mas_vendidos,
    reporte_ingresos_inventario,
    reporte_ventas_sin_stock,
    reporte_mensual,
    reporte_por_producto,
    reporte_por_metodo_pago,
    dashboard_resumen
)

router = APIRouter()


@router.get("/ventas-diarias")
def ventas_diarias(fecha: date, db: Session = Depends(get_db)):
    """Reporte de ventas de un día específico"""
    return reporte_ventas_diarias(db, fecha)


@router.get("/productos-mas-vendidos")
def productos_mas_vendidos(
    fecha_inicio: date,
    fecha_fin: date,
    db: Session = Depends(get_db)
):
    """Top productos más vendidos en un rango de fechas"""
    return reporte_productos_mas_vendidos(db, fecha_inicio, fecha_fin)


@router.get("/ingresos-inventario")
def ingresos_inventario(
    fecha_inicio: date,
    fecha_fin: date,
    db: Session = Depends(get_db)
):
    """Reporte de ingresos de inventario"""
    return reporte_ingresos_inventario(db, fecha_inicio, fecha_fin)


@router.get("/ventas-sin-stock")
def ventas_sin_stock(db: Session = Depends(get_db)):
    """Reporte de productos con ventas sin stock"""
    return reporte_ventas_sin_stock(db)


@router.get("/mensual")
def mensual(
    year: int = Query(..., ge=2020, le=2100),
    month: int = Query(..., ge=1, le=12),
    db: Session = Depends(get_db)
):
    """Reporte mensual consolidado"""
    return reporte_mensual(db, year, month)


@router.get("/por-producto")
def por_producto(db: Session = Depends(get_db)):
    """Reporte de ventas por producto (histórico)"""
    return reporte_por_producto(db)


@router.get("/por-metodo-pago")
def por_metodo_pago(db: Session = Depends(get_db)):
    """Reporte de ventas por método de pago (histórico)"""
    return reporte_por_metodo_pago(db)


@router.get("/dashboard")
def dashboard(db: Session = Depends(get_db)):
    """Dashboard con resumen general del negocio"""
    return dashboard_resumen(db)


@router.get("/exportar/ventas-xlsx")
def exportar_ventas_xlsx(
    fecha_desde: Optional[date] = None,
    fecha_hasta: Optional[date] = None,
    db: Session = Depends(get_db),
):
    """Exporta ventas y resumen a Excel (.xlsx)."""
    try:
        contenido = generar_excel_ventas(db, fecha_desde, fecha_hasta)
        sufijo = f"{fecha_desde or 'inicio'}_{fecha_hasta or date.today().isoformat()}"
        return Response(
            content=contenido,
            media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            headers={"Content-Disposition": f'attachment; filename="ventas_{sufijo}.xlsx"'},
        )
    except RuntimeError as e:
        raise HTTPException(status_code=501, detail=str(e))


@router.get("/exportar/movimientos-xlsx")
def exportar_movimientos_xlsx(
    tipo: Optional[str] = None,
    buscar: Optional[str] = None,
    fecha_desde: Optional[date] = None,
    fecha_hasta: Optional[date] = None,
    db: Session = Depends(get_db),
):
    """Exporta movimientos de inventario y resumen a Excel (.xlsx)."""
    try:
        contenido = generar_excel_movimientos(db, tipo, buscar, fecha_desde, fecha_hasta)
        sufijo = f"{fecha_desde or 'inicio'}_{fecha_hasta or date.today().isoformat()}"
        return Response(
            content=contenido,
            media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            headers={"Content-Disposition": f'attachment; filename="movimientos_{sufijo}.xlsx"'},
        )
    except RuntimeError as e:
        raise HTTPException(status_code=501, detail=str(e))


@router.get("/exportar/respaldo-json")
def exportar_respaldo_json(db: Session = Depends(get_db)):
    """Exporta respaldo técnico completo en JSON."""
    payload = generar_respaldo_json(db)
    nombre = f"trueno_respaldo_{date.today().isoformat()}.json"
    return Response(
        content=json.dumps(payload, ensure_ascii=False, indent=2),
        media_type="application/json",
        headers={"Content-Disposition": f'attachment; filename="{nombre}"'},
    )