from __future__ import annotations

import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from core.security import (
    create_access_token,
    get_current_user,
    hash_password,
    normalizar_usuario,
    require_admin,
    verify_password,
)
from database import get_db
from models.usuario import Usuario
from services.telegram_service import telegram_service

router = APIRouter()


class LoginRequest(BaseModel):
    username: str = Field(..., min_length=1, max_length=60)
    password: str = Field(..., min_length=1, max_length=128)


class UsuarioCreateRequest(BaseModel):
    username: str = Field(..., min_length=2, max_length=60)
    nombre: str = Field(..., min_length=1, max_length=120)
    telefono: Optional[str] = Field(None, max_length=40)
    telegram_chat_id: Optional[str] = Field(None, max_length=60)
    password: str = Field(..., min_length=6, max_length=128)
    rol: str = Field("vendedor", pattern="^(admin|vendedor)$")


class UsuarioUpdateRequest(BaseModel):
    nombre: Optional[str] = Field(None, min_length=1, max_length=120)
    telefono: Optional[str] = Field(None, max_length=40)
    telegram_chat_id: Optional[str] = Field(None, max_length=60)
    password: Optional[str] = Field(None, min_length=6, max_length=128)
    rol: Optional[str] = Field(None, pattern="^(admin|vendedor)$")
    activo: Optional[bool] = None
    verificado: Optional[bool] = None


class VerificarCodigoRequest(BaseModel):
    codigo: str = Field(..., min_length=4, max_length=10)


class PerfilUpdateRequest(BaseModel):
    """Actualización de perfil propio (nombre y teléfono). No permite cambiar rol/username."""
    nombre: Optional[str] = Field(None, min_length=1, max_length=120)
    telefono: Optional[str] = Field(None, max_length=40)


def _serializar_usuario(u: Usuario) -> dict:
    return {
        "id": u.id,
        "username": u.username,
        "nombre": u.nombre,
        "telefono": u.telefono,
        "telegram_chat_id": u.telegram_chat_id,
        "rol": u.rol,
        "activo": u.activo,
        "verificado": bool(u.verificado),
        "fecha_creacion": u.fecha_creacion,
    }


@router.post("/login")
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    username_norm = normalizar_usuario(payload.username)
    user = db.query(Usuario).filter(Usuario.username == username_norm).first()

    if not user or not user.activo or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario o contraseña incorrectos.",
        )

    token = create_access_token(user.id, user.username, user.rol)
    return {
        "access_token": token,
        "token_type": "bearer",
        "usuario": _serializar_usuario(user),
    }


@router.get("/me")
def me(user: Usuario = Depends(get_current_user)):
    return _serializar_usuario(user)


@router.patch("/perfil")
def actualizar_perfil(
    payload: PerfilUpdateRequest,
    db: Session = Depends(get_db),
    current_user: Usuario = Depends(get_current_user),
):
    """
    Actualiza el perfil del usuario autenticado (nombre y teléfono).
    Solo permite cambiar campos propios; no modifica rol, username ni estado.
    """
    if payload.nombre is not None:
        nombre_limpio = payload.nombre.strip()
        if not nombre_limpio:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El nombre no puede estar vacío.",
            )
        current_user.nombre = nombre_limpio

    if payload.telefono is not None:
        current_user.telefono = payload.telefono.strip() or None

    db.commit()
    db.refresh(current_user)
    return _serializar_usuario(current_user)


@router.get("/usuarios")
def listar_usuarios(
    db: Session = Depends(get_db),
    _: Usuario = Depends(require_admin),
):
    usuarios = db.query(Usuario).order_by(Usuario.id.asc()).all()
    return [_serializar_usuario(u) for u in usuarios]


@router.post("/usuarios", status_code=201)
def crear_usuario(
    payload: UsuarioCreateRequest,
    db: Session = Depends(get_db),
    _: Usuario = Depends(require_admin),
):
    username_norm = normalizar_usuario(payload.username)
    if db.query(Usuario).filter(Usuario.username == username_norm).first():
        raise HTTPException(status_code=400, detail="Ese usuario ya existe.")

    nuevo = Usuario(
        username=username_norm,
        nombre=payload.nombre.strip(),
        telefono=(payload.telefono or "").strip() or None,
        telegram_chat_id=(payload.telegram_chat_id or "").strip() or None,
        password_hash=hash_password(payload.password),
        rol=payload.rol,
        activo=True,
        verificado=False,
    )
    db.add(nuevo)
    db.commit()
    db.refresh(nuevo)
    return _serializar_usuario(nuevo)


@router.patch("/usuarios/{user_id}")
def actualizar_usuario(
    user_id: int,
    payload: UsuarioUpdateRequest,
    db: Session = Depends(get_db),
    admin: Usuario = Depends(require_admin),
):
    user = db.query(Usuario).filter(Usuario.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Usuario no encontrado.")

    if user.id == admin.id and payload.activo is False:
        raise HTTPException(status_code=400, detail="No puedes desactivar tu propio usuario.")

    if payload.nombre is not None:
        user.nombre = payload.nombre.strip()
    if payload.telefono is not None:
        user.telefono = payload.telefono.strip() or None
    if payload.telegram_chat_id is not None:
        user.telegram_chat_id = payload.telegram_chat_id.strip() or None
    if payload.password is not None:
        user.password_hash = hash_password(payload.password)
    if payload.rol is not None:
        user.rol = payload.rol
    if payload.activo is not None:
        user.activo = payload.activo
    if payload.verificado is not None:
        user.verificado = payload.verificado

    db.commit()
    db.refresh(user)
    return _serializar_usuario(user)


@router.post("/usuarios/{user_id}/enviar-codigo")
async def enviar_codigo_verificacion(
    user_id: int,
    db: Session = Depends(get_db),
    current: Usuario = Depends(get_current_user),
):
    """Genera un código de 6 dígitos (válido 15 min) y lo envía por Telegram si está configurado."""
    if current.rol != "admin" and current.id != user_id:
        raise HTTPException(status_code=403, detail="No autorizado.")

    user = db.query(Usuario).filter(Usuario.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Usuario no encontrado.")

    codigo = f"{secrets.randbelow(900000) + 100000}"
    user.codigo_verificacion = codigo
    user.codigo_expira_en = datetime.now(timezone.utc) + timedelta(minutes=15)
    db.commit()

    mensaje = (
        f"🔐 <b>Código de verificación Trueno Motors</b>\n\n"
        f"Usuario: <code>{user.username}</code>\n"
        f"Código: <b>{codigo}</b>\n"
        f"Expira en 15 minutos."
    )

    enviado = False
    token = telegram_service._obtener_configuracion_env("TELEGRAM_TOKEN")
    if token and user.telegram_chat_id:
        enviado = await telegram_service._enviar_mensaje_individual(
            token, user.telegram_chat_id, mensaje
        )
    elif token:
        res = await telegram_service.enviar_alertas(db, mensaje)
        enviado = bool(res.get("exitos"))

    return {
        "mensaje": "Código enviado por Telegram." if enviado else "Código generado (Telegram no configurado o sin chat_id).",
        "enviado_telegram": enviado,
        # Solo visible para el admin si Telegram aún no está configurado para poder compartirlo manualmente.
        "codigo_manual": codigo if (not enviado and current.rol == "admin") else None,
    }


@router.post("/verificar-codigo")
def verificar_codigo(
    payload: VerificarCodigoRequest,
    db: Session = Depends(get_db),
    user: Usuario = Depends(get_current_user),
):
    codigo_ingresado = payload.codigo.strip()
    if not user.codigo_verificacion or not user.codigo_expira_en:
        raise HTTPException(status_code=400, detail="No hay ningún código pendiente.")

    expira = user.codigo_expira_en
    if expira.tzinfo is None:
        expira = expira.replace(tzinfo=timezone.utc)
    if datetime.now(timezone.utc) > expira:
        raise HTTPException(status_code=400, detail="El código expiró. Solicita uno nuevo.")

    if codigo_ingresado != user.codigo_verificacion:
        raise HTTPException(status_code=400, detail="Código incorrecto.")

    user.verificado = True
    user.codigo_verificacion = None
    user.codigo_expira_en = None
    db.commit()
    return {"mensaje": "Número verificado correctamente.", "usuario": _serializar_usuario(user)}
