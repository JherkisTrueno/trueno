from sqlalchemy import Boolean, Column, DateTime, Integer, String
from sqlalchemy.sql import func

from database import Base


class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String(60), unique=True, nullable=False, index=True)
    nombre = Column(String(120), nullable=False)
    telefono = Column(String(40), nullable=True)
    telegram_chat_id = Column(String(60), nullable=True)
    password_hash = Column(String(256), nullable=False)
    rol = Column(String(20), nullable=False, default="vendedor")  # admin | vendedor
    activo = Column(Boolean, nullable=False, default=True)
    verificado = Column(Boolean, nullable=False, default=False)
    codigo_verificacion = Column(String(10), nullable=True)
    codigo_expira_en = Column(DateTime(timezone=True), nullable=True)
    fecha_creacion = Column(DateTime(timezone=True), server_default=func.now())
