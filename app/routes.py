import socket

from flask import Blueprint, current_app, jsonify, render_template


main = Blueprint("main", __name__)


def get_application_info():
    """
    Obtiene información de la instancia actual de la aplicación.

    El hostname permitirá identificar posteriormente qué contenedor
    o Pod de Kubernetes está procesando cada solicitud.
    """

    return {
        "name": current_app.config["APP_NAME"],
        "version": current_app.config["APP_VERSION"],
        "environment": current_app.config["APP_ENV"],
        "hostname": socket.gethostname(),
        "status": "healthy",
    }


@main.get("/")
def index():
    """
    Renderiza la página principal del laboratorio DevOps.
    """

    return render_template(
        "index.html",
        info=get_application_info(),
    )


@main.get("/health")
def health():
    """
    Verifica que la aplicación está en ejecución.

    Este endpoint será utilizado posteriormente por la
    liveness probe de Kubernetes.
    """

    return jsonify({"status": "healthy"}), 200


@main.get("/ready")
def ready():
    """
    Indica que la aplicación puede recibir solicitudes.

    Actualmente no existen dependencias externas que validar.
    Este endpoint será utilizado por la readiness probe.
    """

    return jsonify({"status": "ready"}), 200


@main.get("/api/info")
def info():
    """
    Devuelve información de la aplicación en formato JSON.
    """

    return jsonify(get_application_info()), 200