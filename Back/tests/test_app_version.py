import main


def test_app_version_usa_github_si_no_hay_config(client, monkeypatch):
    monkeypatch.setattr(main, "_config_valor", lambda clave, env: "")
    monkeypatch.setattr(main, "_ultima_version_github", lambda: "1.0.42")

    response = client.get("/app/version")

    assert response.status_code == 200
    data = response.json()
    assert data["version_actual"] == "1.0.42"
    assert data["version_minima"] == "1.0.0"
    assert data["url_descarga"].endswith("/app-arm64-v8a-release.apk")
    assert data["actualizacion_obligatoria"] is False


def test_app_version_respeta_configuracion_manual(client, monkeypatch):
    valores = {
        "app_version_actual": "2.0.0",
        "app_version_minima": "1.5.0",
        "app_url_descarga": "https://ejemplo.com/trueno.apk",
        "app_actualizacion_obligatoria": "true",
    }
    monkeypatch.setattr(main, "_config_valor", lambda clave, env: valores.get(clave, ""))

    response = client.get("/app/version")

    assert response.status_code == 200
    data = response.json()
    assert data["version_actual"] == "2.0.0"
    assert data["version_minima"] == "1.5.0"
    assert data["url_descarga"] == "https://ejemplo.com/trueno.apk"
    assert data["actualizacion_obligatoria"] is True
