from app import create_app


def test_application_uses_default_configuration(app):
    """
    Verifica que la aplicación utilice sus valores
    predeterminados cuando no existen variables de entorno.
    """

    assert app.config["APP_NAME"] == "DevOps Demo App"
    assert app.config["APP_VERSION"] == "0.1.0"
    assert app.config["APP_ENV"] == "development"


def test_application_reads_environment_variables(monkeypatch):
    """
    Verifica que las variables de entorno permitan modificar
    la configuración sin alterar el código fuente.

    Este comportamiento será necesario para desplegar
    la misma imagen Docker en staging y producción.
    """

    # Configurar un entorno de despliegue alternativo.
    monkeypatch.setenv("APP_NAME", "DevOps Test App")
    monkeypatch.setenv("APP_VERSION", "1.0.0")
    monkeypatch.setenv("APP_ENV", "staging")

    application = create_app()

    # Comprobar que Flask utiliza las configuraciones externas.
    assert application.config["APP_NAME"] == "DevOps Test App"
    assert application.config["APP_VERSION"] == "1.0.0"
    assert application.config["APP_ENV"] == "staging"


def test_application_instances_are_independent():
    """
    Verifica que la configuración de una instancia Flask
    no modifique la configuración de otra instancia.

    Valida el aislamiento proporcionado por el patrón
    Application Factory.
    """

    first_application = create_app()
    second_application = create_app()

    first_application.config["APP_ENV"] = "production"

    assert first_application is not second_application
    assert first_application.config["APP_ENV"] == "production"
    assert second_application.config["APP_ENV"] == "development"