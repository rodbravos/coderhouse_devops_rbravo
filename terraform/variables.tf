# Socket utilizado para establecer la conexión con Docker.
variable "docker_host" {
  description = "Dirección del motor Docker local."
  type        = string
  default     = "unix:///var/run/docker.sock"
  nullable    = false
}

# Nombre del contenedor que proporcionará el registry local.
variable "registry_name" {
  description = "Nombre del contenedor Docker Registry."
  type        = string
  default     = "coderhouse-devops-registry"
  nullable    = false
}

# Puerto publicado por el registry en el equipo anfitrión.
variable "registry_port" {
  description = "Puerto local utilizado para publicar y recuperar imágenes."
  type        = number
  default     = 5001
  nullable    = false

  validation {
    condition = (
      var.registry_port >= 1024 &&
      var.registry_port <= 65535 &&
      floor(var.registry_port) == var.registry_port
    )

    error_message = "El puerto del registry debe ser un número entero entre 1024 y 65535."
  }
}

# Nombre utilizado para identificar el clúster Kubernetes local.
variable "cluster_name" {
  description = "Nombre del clúster Kubernetes administrado mediante Kind."
  type        = string
  default     = "coderhouse-devops"
  nullable    = false
}


# Imagen oficial utilizada para aprovisionar el nodo Kubernetes.
# Se fija el digest para garantizar construcciones reproducibles.
variable "cluster_node_image" {
  description = "Imagen del nodo Kubernetes utilizado por Kind."
  type        = string
  default     = "kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed"
  nullable    = false
}

# Puerto HTTP reservado para acceder posteriormente
# a las aplicaciones desplegadas mediante Ingress.
variable "cluster_http_port" {
  description = "Puerto HTTP publicado en el equipo anfitrión."
  type        = number
  default     = 8088
  nullable    = false

  validation {
    condition = (
      var.cluster_http_port >= 1024 &&
      var.cluster_http_port <= 65535 &&
      floor(var.cluster_http_port) == var.cluster_http_port
    )

    error_message = "El puerto HTTP debe ser un entero entre 1024 y 65535."
  }
}

# Permitir utilizar el mismo kubeconfig desde el runner local.
variable "cluster_kubeconfig_path" {
  description = "Ruta personalizada del kubeconfig del cluster."
  type        = string
  default     = null
}