import pytest

from app import create_app


@pytest.fixture(autouse=True)
def clean_environment(monkeypatch):
    """
    Aísla las pruebas de las variables de entorno externas.

    Cada prueba comienza sin configuraciones personalizadas
    de la aplicación, evitando que los resultados dependan
    del equipo o contenedor donde se ejecuten.

    Pytest restaura las variables originales al finalizar
    cada prueba.
    """

    monkeypatch.delenv("APP_NAME", raising=False)
    monkeypatch.delenv("APP_VERSION", raising=False)
    monkeypatch.delenv("APP_ENV", raising=False)


@pytest.fixture
def app():
    """
    Crea una instancia independiente de Flask para cada prueba.

    El modo TESTING permite que las excepciones sean propagadas
    al entorno de pruebas para detectar errores correctamente.
    """

    application = create_app()

    application.config.update(
        TESTING=True,
    )

    return application


@pytest.fixture
def client(app):
    """
    Proporciona un cliente HTTP de pruebas.

    Permite ejecutar solicitudes directamente sobre Flask
    sin iniciar un servidor web ni publicar puertos.
    """

    return app.test_client()