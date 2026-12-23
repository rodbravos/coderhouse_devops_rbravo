import pytest


def test_home_page_returns_successful_response(client):
    """
    Verifica que la página principal esté disponible
    y renderice correctamente la información de la aplicación.
    """

    response = client.get("/")
    content = response.get_data(as_text=True)

    assert response.status_code == 200
    assert response.mimetype == "text/html"

    assert "DevOps Demo App" in content
    assert "0.1.0" in content
    assert "development" in content


def test_stylesheet_is_available(client):
    """
    Verifica que los archivos estáticos necesarios
    para la interfaz web estén disponibles.
    """

    response = client.get("/static/css/styles.css")

    assert response.status_code == 200
    assert response.mimetype == "text/css"
    assert b"--background" in response.data


def test_health_endpoint_returns_healthy_status(client):
    """
    Verifica el contrato de respuesta del endpoint de salud.

    Kubernetes utilizará posteriormente este endpoint
    para comprobar que el contenedor continúa funcionando.
    """

    response = client.get("/health")

    assert response.status_code == 200
    assert response.is_json
    assert response.get_json() == {
        "status": "healthy",
    }


def test_readiness_endpoint_returns_ready_status(client):
    """
    Verifica que la aplicación informe correctamente
    su disponibilidad para recibir solicitudes.
    """

    response = client.get("/ready")

    assert response.status_code == 200
    assert response.is_json
    assert response.get_json() == {
        "status": "ready",
    }


def test_application_info_returns_expected_data(client, monkeypatch):
    """
    Verifica la estructura y contenido de la información
    proporcionada por la aplicación en formato JSON.
    """

    # Simular el hostname de una instancia Kubernetes.
    monkeypatch.setattr(
        "app.routes.socket.gethostname",
        lambda: "devops-test-pod",
    )

    response = client.get("/api/info")

    assert response.status_code == 200
    assert response.is_json

    assert response.get_json() == {
        "name": "DevOps Demo App",
        "version": "0.1.0",
        "environment": "development",
        "hostname": "devops-test-pod",
        "status": "healthy",
    }


def test_unknown_route_returns_not_found(client):
    """
    Verifica que una ruta inexistente responda con HTTP 404
    en lugar de entregar una respuesta exitosa incorrecta.
    """

    response = client.get("/non-existent-route")

    assert response.status_code == 404


@pytest.mark.parametrize(
    "path",
    [
        "/",
        "/health",
        "/ready",
        "/api/info",
    ],
)
def test_post_method_is_not_allowed(client, path):
    """
    Verifica que los endpoints de solo lectura rechacen
    solicitudes realizadas mediante el método POST.

    Cada ruta constituye un caso de prueba independiente.
    """

    response = client.post(path)

    assert response.status_code == 405


def test_home_page_escapes_html_content(app, client):
    """
    Verifica que la plantilla HTML escape contenido dinámico.

    Esta prueba ayuda a detectar regresiones relacionadas
    con la inserción de contenido HTML no esperado.
    """

    app.config["APP_NAME"] = "<strong>Injected content</strong>"

    response = client.get("/")
    content = response.get_data(as_text=True)

    assert response.status_code == 200

    # El contenido no debe interpretarse como HTML.
    assert "<strong>Injected content</strong>" not in content

    # Debe aparecer como texto escapado en la plantilla.
    assert "&lt;strong&gt;Injected content&lt;/strong&gt;" in content