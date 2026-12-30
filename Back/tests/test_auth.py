from fastapi.testclient import TestClient

from core.security import get_current_user, hash_password
from main import app
from models.usuario import Usuario


def test_login_normaliza_usuario_y_protege_rutas(db_session):
    db_session.add(
        Usuario(
            username="admin",
            nombre="Admin",
            password_hash=hash_password("Secreta123"),
            rol="admin",
            activo=True,
        )
    )
    db_session.commit()

    from database import get_db

    def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides.pop(get_current_user, None)
    try:
        with TestClient(app) as raw_client:
            # Sin token -> 401
            assert raw_client.get("/productos/").status_code == 401
            # Health sigue público
            assert raw_client.get("/health").status_code == 200
            # Contraseña distinta por mayúsculas/minúsculas -> 401
            bad = raw_client.post("/auth/login", json={"username": "ADMIN", "password": "secreta123"})
            assert bad.status_code == 401
            # Usuario con mayúsculas/espacios se normaliza a minúsculas -> 200
            ok = raw_client.post("/auth/login", json={"username": "  AdMiN  ", "password": "Secreta123"})
            assert ok.status_code == 200
            token = ok.json()["access_token"]
            assert ok.json()["usuario"]["username"] == "admin"
            # Con token -> 200
            me = raw_client.get("/auth/me", headers={"Authorization": f"Bearer {token}"})
            assert me.status_code == 200
            assert me.json()["username"] == "admin"
    finally:
        app.dependency_overrides.clear()


def test_retiro_caja_descuenta_efectivo_esperado(client, caja_abierta):
    res = client.post(
        "/caja/retiros",
        json={"monto": 25.0, "categoria": "casa", "motivo": "Mercado"},
    )
    assert res.status_code == 201
    estado = client.get("/caja/estado").json()
    assert estado["turno"]["retiros_efectivo"] == 25.0
    assert estado["turno"]["total_esperado_caja"] == 75.0

    lista = client.get("/caja/retiros", params={"solo_turno_actual": True}).json()
    assert lista["cantidad"] == 1
    assert lista["total_retiros"] == 25.0


def test_admin_usuarios_y_verificacion_codigo(db_session, monkeypatch):
    from database import get_db

    monkeypatch.delenv("TELEGRAM_TOKEN", raising=False)

    admin = Usuario(
        username="jherkis",
        nombre="Jherkis",
        password_hash=hash_password("Secreta123"),
        rol="admin",
        activo=True,
        verificado=True,
    )
    db_session.add(admin)
    db_session.commit()
    db_session.refresh(admin)

    def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides.pop(get_current_user, None)
    try:
        with TestClient(app) as c:
            admin_token = c.post(
                "/auth/login",
                json={"username": "JHERKIS", "password": "Secreta123"},
            ).json()["access_token"]
            hdr_admin = {"Authorization": f"Bearer {admin_token}"}

            creado = c.post(
                "/auth/usuarios",
                headers=hdr_admin,
                json={
                    "username": "  Carlos ",
                    "nombre": "Carlos Perez",
                    "telefono": "70000001",
                    "password": "PassUser1",
                    "rol": "vendedor",
                },
            )
            assert creado.status_code == 201
            uid = creado.json()["id"]
            assert creado.json()["username"] == "carlos"
            assert creado.json()["verificado"] is False

            # Generar código (sin Telegram en test -> devuelve codigo_manual al admin)
            env = c.post(f"/auth/usuarios/{uid}/enviar-codigo", headers=hdr_admin)
            assert env.status_code == 200
            codigo = env.json()["codigo_manual"]
            assert codigo and len(codigo) == 6

            # Verificar como el usuario nuevo
            user_token = c.post(
                "/auth/login",
                json={"username": "carlos", "password": "PassUser1"},
            ).json()["access_token"]
            ver = c.post(
                "/auth/verificar-codigo",
                headers={"Authorization": f"Bearer {user_token}"},
                json={"codigo": codigo},
            )
            assert ver.status_code == 200
            assert ver.json()["usuario"]["verificado"] is True
    finally:
        app.dependency_overrides.clear()


