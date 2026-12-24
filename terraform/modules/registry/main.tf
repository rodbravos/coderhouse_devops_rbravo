# ==================================================
# RECURSO 1: IMAGEN DOCKER
# ==================================================

# Descargar y administrar la imagen utilizada por el registry.
resource "docker_image" "registry" {
  name = var.registry_image

  # Conservar la imagen local cuando se destruya
  # la infraestructura para facilitar su reutilización.
  keep_locally = true
}


# ==================================================
# RECURSO 2: VOLUMEN PERSISTENTE
# ==================================================

# Almacenar las imágenes publicadas independientemente
# del ciclo de vida del contenedor Registry.
resource "docker_volume" "registry_data" {
  name = "${var.registry_name}-data"

  labels {
    label = "project"
    value = "coderhouse-devops"
  }

  labels {
    label = "managed-by"
    value = "terraform"
  }
}


# ==================================================
# RECURSO 3: CONTENEDOR REGISTRY
# ==================================================

# Ejecutar el servicio Registry sobre Docker local.
resource "docker_container" "registry" {
  name  = var.registry_name
  image = docker_image.registry.image_id

  # Reiniciar el servicio automáticamente, excepto
  # cuando haya sido detenido explícitamente.
  restart = "unless-stopped"

  # Deshabilitar la exportación de trazas hacia
  # un colector OpenTelemetry que aún no existe.
  env = [
    "OTEL_TRACES_EXPORTER=none"
  ]

  # Publicar el servicio exclusivamente en localhost.
  ports {
    internal = 5000
    external = var.registry_port
    ip       = "127.0.0.1"
    protocol = "tcp"
  }

  # Conservar las imágenes publicadas en un volumen
  # independiente del contenedor.
  volumes {
    volume_name    = docker_volume.registry_data.name
    container_path = "/var/lib/registry"
    read_only      = false
  }

  # Etiquetas para identificar y clasificar los recursos.
  labels {
    label = "project"
    value = "coderhouse-devops"
  }

  labels {
    label = "environment"
    value = "local"
  }

  labels {
    label = "component"
    value = "registry"
  }

  labels {
    label = "managed-by"
    value = "terraform"
  }
}