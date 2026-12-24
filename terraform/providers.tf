# Provider encargado de administrar los recursos Docker.
# La dirección del motor Docker se obtiene desde una variable
# para evitar rutas específicas de un usuario o equipo.
provider "docker" {
  host = var.docker_host
}

# Provider encargado de aprovisionar el clúster Kubernetes.
provider "kind" {}