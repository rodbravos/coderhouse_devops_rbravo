# Nombre del contenedor que ejecutará el registry.
variable "registry_name" {
  description = "Nombre del contenedor Docker Registry."
  type        = string
  nullable    = false
}

# Puerto publicado en el equipo anfitrión.
variable "registry_port" {
  description = "Puerto externo del Docker Registry."
  type        = number
  nullable    = false

  validation {
    condition = (
      var.registry_port >= 1024 &&
      var.registry_port <= 65535 &&
      floor(var.registry_port) == var.registry_port
    )

    error_message = "El puerto debe ser un entero entre 1024 y 65535."
  }
}

# Imagen utilizada para ejecutar el servicio Registry.
variable "registry_image" {
  description = "Imagen Docker utilizada por el registry."
  type        = string
  default     = "registry:3"
  nullable    = false
}