import os

from flask import Flask


def create_app():
    """
    Crea y configura una instancia de la aplicación Flask.

    La configuración mediante variables de entorno permite ejecutar
    la misma aplicación en desarrollo, staging y producción sin
    modificar el código fuente.
    """

    app = Flask(__name__)

    # Configuración de la aplicación según el entorno de ejecución.
    app.config.from_mapping(
        APP_NAME=os.getenv("APP_NAME", "DevOps Demo App"),
        APP_VERSION=os.getenv("APP_VERSION", "0.1.0"),
        APP_ENV=os.getenv("APP_ENV", "development"),
    )

    # Registrar las rutas disponibles en la aplicación.
    from app.routes import main

    app.register_blueprint(main)

    # Incorporar cabeceras de seguridad a todas las respuestas
    # generadas por la aplicación, incluyendo páginas de error.
    @app.after_request
    def add_security_headers(response):
        # Restringir los recursos que puede cargar el navegador.
        response.headers["Content-Security-Policy"] = (
            "default-src 'none'; "
            "style-src 'self'; "
            "img-src 'self'; "
            "script-src 'none'; "
            "object-src 'none'; "
            "base-uri 'none'; "
            "frame-ancestors 'none'; "
            "form-action 'none'"
        )

        # Impedir que la aplicación sea incorporada en frames.
        response.headers["X-Frame-Options"] = "DENY"

        # Impedir que el navegador interprete un contenido
        # utilizando un tipo MIME diferente al declarado.
        response.headers["X-Content-Type-Options"] = "nosniff"

        return response

    return app