from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks, Query
from sqlalchemy.orm import Session
from sqlalchemy.sql import func
from pydantic import BaseModel, Field
from typing import Optional
from datetime import date, datetime

from database import get_db
from core.security import get_current_user
from models.caja import TurnoCaja, EstadoTurnoEnum, MovimientoCaja
from models.usuario import Usuario
from routers.sistema import generar_y_enviar_backup
from models.venta import Venta, EstadoVentaEnum, MetodoPagoEnum

router = APIRouter()

class AbrirCajaRequest(BaseModel):
    monto_inicial: float

class RetiroCajaRequest(BaseModel):
    monto: float = Field(..., gt=0)
    categoria: str = Field("personal", pattern="^(personal|casa|tienda|otro)$")
    motivo: str = Field(..., min_length=2, max_length=200)

@router.get("/estado")
def estado_caja(db: Session = Depends(get_db)):
    turno = db.query(TurnoCaja).filter(TurnoCaja.estado == EstadoTurnoEnum.abierto).first()
    if not turno:
        return {"abierta": False, "turno": None}
    
    # Calcular ingresos
    efectivo = db.query(func.sum(Venta.total)).filter(
        Venta.turno_id == turno.id, 
        Venta.metodo_pago == MetodoPagoEnum.efectivo,
        Venta.estado == EstadoVentaEnum.completa
    ).scalar() or 0.0
    
    qr = db.query(func.sum(Venta.total)).filter(
        Venta.turno_id == turno.id, 
        Venta.metodo_pago == MetodoPagoEnum.qr,
        Venta.estado == EstadoVentaEnum.completa
    ).scalar() or 0.0

    retiros = db.query(func.sum(MovimientoCaja.monto)).filter(
        MovimientoCaja.turno_id == turno.id
    ).scalar() or 0.0

    total_esperado_caja = turno.monto_inicial + efectivo - retiros

    return {
        "abierta": True,
        "turno": {
            "id": turno.id,
            "fecha_apertura": turno.fecha_apertura,
            "monto_inicial": turno.monto_inicial,
            "ingresos_efectivo": efectivo,
            "ingresos_qr": qr,
            "retiros_efectivo": retiros,
            "total_esperado_caja": total_esperado_caja
        }
    }

@router.post("/abrir")
def abrir_caja(req: AbrirCajaRequest, db: Session = Depends(get_db)):
    if req.monto_inicial < 0:
        raise HTTPException(status_code=400, detail="El monto inicial no puede ser negativo.")

    abierto = db.query(TurnoCaja).filter(TurnoCaja.estado == EstadoTurnoEnum.abierto).first()
    if abierto:
        raise HTTPException(status_code=400, detail="Ya hay un turno de caja abierto.")
    
    nuevo_turno = TurnoCaja(monto_inicial=req.monto_inicial)
    db.add(nuevo_turno)
    db.commit()
    db.refresh(nuevo_turno)
    return nuevo_turno

@router.post("/cerrar")
def cerrar_caja(background_tasks: BackgroundTasks, db: Session = Depends(get_db)):
    turno = db.query(TurnoCaja).filter(TurnoCaja.estado == EstadoTurnoEnum.abierto).first()
    if not turno:
        raise HTTPException(status_code=400, detail="No hay ningun turno abierto.")
    
    turno.estado = EstadoTurnoEnum.cerrado
    turno.fecha_cierre = func.now()
    db.commit()
    
    # 🚀 Disparar backup automático al cerrar el turno
    background_tasks.add_task(generar_y_enviar_backup)
    
    return {"mensaje": "Caja cerrada correctamente. Backup iniciado.", "turno_id": turno.id}


@router.post("/retiros", status_code=201)
def registrar_retiro(
    req: RetiroCajaRequest,
    db: Session = Depends(get_db),
    current_user: Usuario = Depends(get_current_user),
):
    """Registra una salida/retiro de efectivo de la caja abierta (casa, personal, tienda)."""
    turno = db.query(TurnoCaja).filter(TurnoCaja.estado == EstadoTurnoEnum.abierto).first()
    if not turno:
        raise HTTPException(status_code=400, detail="Debes abrir la caja antes de registrar un retiro.")

    retiro = MovimientoCaja(
        turno_id=turno.id,
        categoria=req.categoria,
        monto=round(req.monto, 2),
        motivo=req.motivo.strip(),
        usuario_id=current_user.id,
        usuario_nombre=current_user.username,
    )
    db.add(retiro)
    db.commit()
    db.refresh(retiro)
    return {
        "id": retiro.id,
        "turno_id": retiro.turno_id,
        "categoria": retiro.categoria,
        "monto": retiro.monto,
        "motivo": retiro.motivo,
        "usuario_nombre": retiro.usuario_nombre,
        "fecha": retiro.fecha,
    }


@router.get("/retiros")
def listar_retiros(
    fecha_desde: Optional[date] = None,
    fecha_hasta: Optional[date] = None,
    solo_turno_actual: bool = Query(False),
    db: Session = Depends(get_db),
):
    """Lista retiros/gastos de efectivo para cuadre diario o mensual con el cuaderno."""
    q = db.query(MovimientoCaja)
    if solo_turno_actual:
        turno = db.query(TurnoCaja).filter(TurnoCaja.estado == EstadoTurnoEnum.abierto).first()
        if not turno:
            return {"total_retiros": 0.0, "cantidad": 0, "retiros": []}
        q = q.filter(MovimientoCaja.turno_id == turno.id)
    if fecha_desde:
        q = q.filter(MovimientoCaja.fecha >= datetime.combine(fecha_desde, datetime.min.time()))
    if fecha_hasta:
        q = q.filter(MovimientoCaja.fecha <= datetime.combine(fecha_hasta, datetime.max.time()))

    items = q.order_by(MovimientoCaja.fecha.desc()).all()
    total = round(sum(float(r.monto or 0) for r in items), 2)
    return {
        "total_retiros": total,
        "cantidad": len(items),
        "retiros": [
            {
                "id": r.id,
                "turno_id": r.turno_id,
                "categoria": r.categoria,
                "monto": r.monto,
                "motivo": r.motivo,
                "usuario_nombre": r.usuario_nombre,
                "fecha": r.fecha,
            }
            for r in items
        ],
    }
