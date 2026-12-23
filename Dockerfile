# ==================================================
# ETAPA 1: BUILDER
# Preparación de las dependencias de producción.
# ==================================================

FROM python:3.13-slim AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:${PATH}"

WORKDIR /build

# Crear un entorno virtual independiente.
RUN python -m venv /opt/venv

# Copiar únicamente las dependencias de producción.
COPY requirements.txt ./

# Instalar las dependencias necesarias para la aplicación.
RUN pip install --no-cache-dir -r requirements.txt


# ==================================================
# ETAPA 2: RUNTIME
# Imagen final utilizada para ejecutar la aplicación.
# ==================================================

FROM python:3.13-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:${PATH}" \
    APP_ENV=production

WORKDIR /app

# Incorporar las dependencias preparadas en la etapa builder.
COPY --from=builder /opt/venv /opt/venv

# Copiar únicamente el código necesario para la ejecución.
COPY app/ ./app/

# Crear un usuario sin privilegios administrativos.
RUN groupadd --gid 10001 appuser \
    && useradd --uid 10001 \
        --gid 10001 \
        --no-create-home \
        --shell /usr/sbin/nologin \
        appuser

# Ejecutar la aplicación como usuario no privilegiado.
USER 10001:10001

# Puerto interno de la aplicación.
EXPOSE 8000

# Comprobar periódicamente el estado de la aplicación.
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2).close()"]

# Deshabilitar la interfaz de administración mediante socket Unix.
# Kubernetes gestionará el ciclo de vida y escalado de los contenedores.
# Esto evita requerir un directorio personal para el usuario appuser.

# Iniciar Gunicorn utilizando el patrón Application Factory.
CMD ["gunicorn", \
     "--bind", "0.0.0.0:8000", \
     "--workers", "2", \
     "--no-control-socket", \
     "--access-logfile", "-", \
     "--error-logfile", "-", \
     "app:create_app()"]