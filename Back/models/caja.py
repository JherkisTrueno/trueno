from sqlalchemy import Column, DateTime, Enum, Float, ForeignKey, Integer, String
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
import enum

from database import Base

class EstadoTurnoEnum(enum.Enum):
    abierto = "abierto"
    cerrado = "cerrado"

class TurnoCaja(Base):
    __tablename__ = "turnos_caja"

    id = Column(Integer, primary_key=True, index=True)
    
    fecha_apertura = Column(DateTime(timezone=True), server_default=func.now())
    fecha_cierre = Column(DateTime(timezone=True), nullable=True)
    
    monto_inicial = Column(Float, default=0.0)
    estado = Column(Enum(EstadoTurnoEnum), default=EstadoTurnoEnum.abierto)

    # Relación bidireccional se definirá en el backref de Venta.


class MovimientoCaja(Base):
    """Registra retiros/salidas de efectivo de caja (casa, personal, gastos de tienda)."""
    __tablename__ = "movimientos_caja"

    id = Column(Integer, primary_key=True, index=True)
    turno_id = Column(Integer, ForeignKey("turnos_caja.id"), nullable=False, index=True)
    categoria = Column(String(30), nullable=False, default="personal")  # personal | casa | tienda | otro
    monto = Column(Float, nullable=False)
    motivo = Column(String(200), nullable=False)
    usuario_id = Column(Integer, ForeignKey("usuarios.id"), nullable=True)
    usuario_nombre = Column(String(60), nullable=True)
    fecha = Column(DateTime(timezone=True), server_default=func.now())
