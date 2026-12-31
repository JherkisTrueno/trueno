from fastapi import Depends, FastAPI, Request
from fastapi.responses import JSONResponse, FileResponse
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from database import Base, SessionLocal, engine
from core.db_migrations import asegurar_columnas_catalogo
from core.security import ensure_initial_admin, get_current_user
import os
import time
from pathlib import Path

from routers import auth, productos, ventas, alertas, reportes, devoluciones, movimientos, caja, sistema, configuracion
import models.caja  # noqa: F401 (Necesario para que SQLAlchemy registre las tablas)
import models.configuracion  # noqa: F401 (Necesario para que SQLAlchemy registre las tablas)
import models.usuario  # noqa: F401 (Necesario para que SQLAlchemy registre las tablas)

# Crear todas las tablas al iniciar
Base.metadata.create_all(bind=engine)
asegurar_columnas_catalogo(engine)
with SessionLocal() as _db_init:
    ensure_initial_admin(_db_init)

ENVIRONMENT = os.getenv("ENVIRONMENT", "development").lower()
app = FastAPI(
    title="Sistema de Inventario y Ventas - Trueno Motors",
    description="API para gestión de inventario, ventas y reportes de Trueno Motors Uyuni",
    version="1.0.0",
    docs_url="/docs" if ENVIRONMENT != "production" else None,
    redoc_url="/redoc" if ENVIRONMENT != "production" else None,
)

# ✅ CORS restringido por variable de entorno ALLOWED_ORIGINS (coma-separados)
_raw_origins = os.getenv(
    "ALLOWED_ORIGINS",
    "http://localhost:5173,http://127.0.0.1:5173,http://localhost:8000,http://127.0.0.1:8000",
)
_allowed_origins = [o.strip() for o in _raw_origins.split(",") if o.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=_allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)

# ✅ Manejo global de errores inesperados persistente y proactivo
@app.exception_handler(Exception)
async def generic_exception_handler(request: Request, exc: Exception):
    import traceback
    import asyncio
    import datetime
    from services.telegram_service import telegram_service
    
    fecha = datetime.datetime.now().strftime("%d/%m/%Y %H:%M:%S")
    tb_str = traceback.format_exc()
    
    # Mensaje formateado para Telegram (HTML parse mode)
    error_msg = f"❌ <b>CRASH INTERNO TRUENO MOTORS</b> ❌\n\n"
    error_msg += f"<b>Fecha:</b> {fecha}\n"
    error_msg += f"<b>Ruta:</b> <code>{request.method} {request.url.path}</code>\n"
    error_msg += f"<b>Motivo:</b> {str(exc)}\n\n"
    error_msg += f"<b>Traza (resumen):</b>\n<pre>{tb_str[-1200:]}</pre>"
    
    # 1. Escribir en log local persistentemente
    try:
        with open("error_log.txt", "a", encoding="utf-8") as f:
            f.write(f"\n[{fecha}] ERROR {request.method} {request.url.path}\n")
            f.write(tb_str)
            f.write("="*50 + "\n")
    except Exception:
        pass
        
    # 2. Notificar a Telegram (Asíncrono en background)
    try:
        asyncio.create_task(telegram_service.enviar_error_sistema(error_msg))
    except Exception:
        pass

    return JSONResponse(
        status_code=500,
        content={
            "error": "Fallo crítico en el servidor",
            "detalle": "Ocurrió un error no manejado. Se ha notificado al Telegram de los dueños y se guardó en el log de errores."
        }
    )

# ✅ Routers
_auth_dep = [Depends(get_current_user)]
app.include_router(auth.router,          prefix="/auth",          tags=["Autenticación"])
app.include_router(productos.router,     prefix="/productos",     tags=["Productos"],     dependencies=_auth_dep)
app.include_router(ventas.router,        prefix="/ventas",        tags=["Ventas"],        dependencies=_auth_dep)
app.include_router(devoluciones.router,  prefix="/devoluciones",  tags=["Devoluciones"],  dependencies=_auth_dep)
app.include_router(alertas.router,       prefix="/alertas",       tags=["Alertas"],       dependencies=_auth_dep)
app.include_router(reportes.router,      prefix="/reportes",      tags=["Reportes"],      dependencies=_auth_dep)
app.include_router(movimientos.router,   prefix="/movimientos",   tags=["Movimientos"],   dependencies=_auth_dep)
app.include_router(caja.router,          prefix="/caja",          tags=["Caja"],          dependencies=_auth_dep)
app.include_router(sistema.router,       prefix="/sistema",       tags=["Sistema"],       dependencies=_auth_dep)
app.include_router(configuracion.router, prefix="/configuracion", tags=["Configuración"], dependencies=_auth_dep)


_GITHUB_REPO = "JherkisTrueno/trueno"
_github_version_cache: dict[str, object] = {"valor": "", "ultimo": "", "expira": 0.0}


def _config_valor(clave_cfg: str, env_key: str) -> str:
    """Lee un valor de configuración: BD > variable de entorno > '' (vacío)."""
    try:
        with SessionLocal() as db:
            from models.configuracion import Configuracion

            row = db.query(Configuracion).filter(Configuracion.clave == clave_cfg).first()
            if row and row.valor is not None and str(row.valor).strip() != "":
                return str(row.valor).strip()
    except Exception:
        pass
    return os.getenv(env_key, "").strip()


def _normalizar_tag(tag: str) -> str:
    limpio = (tag or "").strip().lstrip("/")
    return limpio[1:] if limpio.lower().startswith("v") else limpio


def _ultima_version_github() -> str:
    """Detecta la última versión publicada en GitHub Releases (caché de 5 min).

    Usa primero el redirect de github.com/releases/latest (sin límite de tasa de la API)
    y como respaldo la API de GitHub. Si todo falla, mantiene la última versión conocida.
    """
    ahora = time.time()
    if ahora < float(_github_version_cache["expira"]):
        return str(_github_version_cache["ultimo"] or _github_version_cache["valor"])

    valor = ""
    try:
        import requests

        r = requests.get(
            f"https://github.com/{_GITHUB_REPO}/releases/latest",
            timeout=5,
            allow_redirects=False,
            headers={"User-Agent": "trueno-backend"},
        )
        location = r.headers.get("location", "")
        if "/releases/tag/" in location:
            tag = location.split("/releases/tag/", 1)[1].split("/")[0].split("?")[0]
            valor = _normalizar_tag(tag)
    except Exception:
        pass

    if not valor:
        try:
            import requests

            r = requests.get(
                f"https://api.github.com/repos/{_GITHUB_REPO}/releases/latest",
                timeout=5,
                headers={"Accept": "application/vnd.github+json", "User-Agent": "trueno-backend"},
            )
            r.raise_for_status()
            valor = _normalizar_tag(str(r.json().get("tag_name") or ""))
        except Exception:
            pass

    if valor:
        _github_version_cache["ultimo"] = valor
        _github_version_cache["valor"] = valor
        _github_version_cache["expira"] = ahora + 300
    else:
        # Cachear el fallo brevemente y devolver la última versión conocida
        _github_version_cache["expira"] = ahora + 60
    return str(_github_version_cache["ultimo"] or "")


@app.get("/app/version", tags=["Sistema"])
def obtener_version_app():
    """Endpoint público para que la app móvil detecte actualizaciones (incluso antes del login).

    Prioridad de configuración: BD > variable de entorno > última release de GitHub.
    Así la app detecta automáticamente cada release publicada por CI sin configuración manual.
    """
    version_actual = _config_valor("app_version_actual", "APP_VERSION_ACTUAL")
    if not version_actual:
        version_actual = _ultima_version_github() or "1.0.0"
    version_minima = _config_valor("app_version_minima", "APP_VERSION_MINIMA") or "1.0.0"
    url_descarga = _config_valor("app_url_descarga", "APP_URL_DESCARGA") or (
        f"https://github.com/{_GITHUB_REPO}/releases/latest/download/app-arm64-v8a-release.apk"
    )
    obligatoria_raw = _config_valor(
        "app_actualizacion_obligatoria", "APP_ACTUALIZACION_OBLIGATORIA"
    )
    return {
        "version_actual": version_actual,
        "version_minima": version_minima,
        "url_descarga": url_descarga,
        "actualizacion_obligatoria": obligatoria_raw.lower() in ("true", "1", "si", "yes"),
    }


@app.get("/health", tags=["Sistema"])
def health_check():
    """Verificar que la API y la base de datos están funcionando"""
    try:
        from database import engine
        with engine.connect() as conn:
            conn.execute(__import__('sqlalchemy').text("SELECT 1"))
        return {"estado": "ok", "base_de_datos": "conectada"}
    except Exception as e:
        return JSONResponse(
            status_code=503,
            content={"estado": "error", "detalle": str(e)}
        )


# ✅ Servir el Frontend Construido (Producción)
frontend_path = os.path.join(os.path.dirname(os.path.dirname(__file__)), "Front", "dist")
uploads_path = Path(__file__).resolve().parent / "uploads"
uploads_path.mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=str(uploads_path)), name="uploads")

# Prefijos de API que NO deben ser interceptados por el catch-all de la SPA
API_PREFIXES = {
    "auth", "productos", "ventas", "devoluciones", "alertas",
    "reportes", "movimientos", "caja", "sistema",
    "configuracion", "health", "app", "docs", "openapi.json", "redoc", "uploads"
}

if os.path.isdir(frontend_path):
    # Primero montar estáticos principales
    app.mount("/assets", StaticFiles(directory=os.path.join(frontend_path, "assets")), name="assets")
    
    # Catch-all para que Vue Router controle la navegación (Single Page Application)
    # Headers para que el navegador NUNCA cachee index.html
    # (los assets con hash en el nombre sí pueden cachearse — su nombre mismo cambia con cada build)
    _NO_CACHE = {
        "Cache-Control": "no-cache, no-store, must-revalidate",
        "Pragma": "no-cache",
        "Expires": "0",
    }

    @app.get("/{full_path:path}", include_in_schema=False)
    async def serve_vue_spa(request: __import__('fastapi').Request, full_path: str):
        accept_header = request.headers.get("accept", "")
        index_html = os.path.join(frontend_path, "index.html")

        # Navegación directa del navegador → siempre index.html sin caché
        if "text/html" in accept_header:
            return FileResponse(index_html, headers=_NO_CACHE)

        # Archivos estáticos que existen (manifest.json, favicon, etc.)
        file_path = os.path.join(frontend_path, full_path)
        if os.path.isfile(file_path):
            return FileResponse(file_path)

        # Fallback SPA: si el path no es un archivo estático conocido, devolver index.html
        # Esto cubre rutas de Vue Router como /pos, /ventas, /productos, etc.
        if full_path and not full_path.startswith(tuple(API_PREFIXES)):
            return FileResponse(index_html, headers=_NO_CACHE)

        return JSONResponse(status_code=404, content={"detail": "Not Found"})
else:
    @app.get("/", tags=["Sistema"])
    def raiz():
        return {
            "sistema": "Trueno Motors - Desarrollo",
            "estado": "Frontend no compilado. Usa 'npm run build' en la carpeta Front."
        }
