from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from typing import Optional

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from database import get_db
from models.usuario import Usuario

# En producción SIEMPRE define SECRET_KEY en las variables de entorno de Render.
_EPHEMERAL_SECRET = secrets.token_hex(32)
TOKEN_EXPIRE_SECONDS = int(os.getenv("AUTH_TOKEN_EXPIRE_HOURS", "24")) * 3600

bearer_scheme = HTTPBearer(auto_error=False)


def _get_secret_key() -> bytes:
    raw = os.getenv("SECRET_KEY", "").strip()
    if not raw or raw == "tu_clave_secreta_aqui_generada_con_openssl":
        if os.getenv("ENVIRONMENT", "development").lower() == "production":
            raise RuntimeError("SECRET_KEY no configurada en producción")
        return _EPHEMERAL_SECRET.encode("utf-8")
    return raw.encode("utf-8")


def normalizar_usuario(username: str) -> str:
    """Normalización de caso: recorta espacios y convierte el usuario a minúsculas."""
    return (username or "").strip().lower()


def hash_password(password: str) -> str:
    salt = secrets.token_hex(16)
    dk = hashlib.scrypt(
        password.encode("utf-8"),
        salt=salt.encode("utf-8"),
        n=2**14,
        r=8,
        p=1,
        dklen=32,
    )
    return f"scrypt${salt}${dk.hex()}"


def verify_password(password: str, stored_hash: str) -> bool:
    try:
        scheme, salt, expected_hex = stored_hash.split("$", 2)
        if scheme != "scrypt":
            return False
        dk = hashlib.scrypt(
            password.encode("utf-8"),
            salt=salt.encode("utf-8"),
            n=2**14,
            r=8,
            p=1,
            dklen=32,
        )
        return hmac.compare_digest(dk.hex(), expected_hex)
    except Exception:
        return False


def _b64url_encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


def create_access_token(user_id: int, username: str, rol: str) -> str:
    now = int(time.time())
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {
        "sub": str(user_id),
        "username": normalizar_usuario(username),
        "rol": rol,
        "iat": now,
        "exp": now + TOKEN_EXPIRE_SECONDS,
    }
    h_b64 = _b64url_encode(json.dumps(header, separators=(",", ":")).encode("utf-8"))
    p_b64 = _b64url_encode(json.dumps(payload, separators=(",", ":")).encode("utf-8"))
    signing_input = f"{h_b64}.{p_b64}".encode("ascii")
    sig = hmac.new(_get_secret_key(), signing_input, hashlib.sha256).digest()
    return f"{h_b64}.{p_b64}.{_b64url_encode(sig)}"


def decode_access_token(token: str) -> Optional[dict]:
    try:
        h_b64, p_b64, sig_b64 = token.split(".")
        signing_input = f"{h_b64}.{p_b64}".encode("ascii")
        expected_sig = hmac.new(_get_secret_key(), signing_input, hashlib.sha256).digest()
        if not hmac.compare_digest(_b64url_encode(expected_sig), sig_b64):
            return None
        payload = json.loads(_b64url_decode(p_b64).decode("utf-8"))
        if int(payload.get("exp", 0)) < int(time.time()):
            return None
        return payload
    except Exception:
        return None


def get_current_user(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> Usuario:
    if not credentials or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="No autenticado. Inicia sesión para continuar.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    payload = decode_access_token(credentials.credentials)
    if not payload or not payload.get("sub"):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user = db.query(Usuario).filter(Usuario.id == int(payload["sub"])).first()
    if not user or not user.activo:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario no válido o desactivado.",
        )
    return user


def require_admin(user: Usuario = Depends(get_current_user)) -> Usuario:
    if user.rol != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Se requieren permisos de administrador.",
        )
    return user


def ensure_initial_admin(db: Session) -> None:
    """Crea el usuario superadmin inicial si aún no existe (idempotente)."""
    admin_user = normalizar_usuario(os.getenv("ADMIN_USERNAME", "jherkis"))
    existe = db.query(Usuario).filter(Usuario.username == admin_user).first()
    if existe:
        return

    admin_pass = os.getenv("ADMIN_PASSWORD", "").strip()
    if not admin_pass:
        # En producción es obligatorio definir ADMIN_PASSWORD en las env vars de Render.
        if os.getenv("ENVIRONMENT", "development").lower() == "production":
            return
        admin_pass = "jherkis18"

    db.add(
        Usuario(
            username=admin_user,
            nombre=os.getenv("ADMIN_NAME", "Jherkis"),
            password_hash=hash_password(admin_pass),
            rol="admin",
            activo=True,
            verificado=True,
        )
    )
    db.commit()
