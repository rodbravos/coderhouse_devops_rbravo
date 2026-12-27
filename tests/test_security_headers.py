import pytest

from app import create_app


@pytest.mark.parametrize(
    ("path", "expected_status"),
    [
        ("/", 200),
        ("/health", 200),
        ("/ready", 200),
        ("/api/info", 200),
        ("/static/css/styles.css", 200),
        ("/robots.txt", 404),
        ("/sitemap.xml", 404),
    ],
)
def test_security_headers_are_present(path, expected_status):
    # Crear una instancia independiente de la aplicación
    # para validar las cabeceras de seguridad.
    app = create_app()
    app.config["TESTING"] = True

    with app.test_client() as client:
        response = client.get(path)

    # Verificar que las medidas de seguridad no alteren
    # el código de respuesta esperado del endpoint.
    assert response.status_code == expected_status

    # Validar la protección contra clickjacking.
    assert response.headers["X-Frame-Options"] == "DENY"

    # Validar la protección contra MIME sniffing.
    assert response.headers["X-Content-Type-Options"] == "nosniff"

    # Comprobar todas las directivas de la política CSP.
    directives = {
        directive.strip()
        for directive in response.headers[
            "Content-Security-Policy"
        ].split(";")
        if directive.strip()
    }

    expected_directives = {
        "default-src 'none'",
        "style-src 'self'",
        "img-src 'self'",
        "script-src 'none'",
        "object-src 'none'",
        "base-uri 'none'",
        "frame-ancestors 'none'",
        "form-action 'none'",
    }

    assert directives == expected_directives