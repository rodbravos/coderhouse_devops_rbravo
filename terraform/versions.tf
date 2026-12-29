terraform {
  # Versiones de Terraform compatibles con el proyecto.
  required_version = ">= 1.17.2, < 2.0.0"

  # Permitir reutilizar el estado local desde el runner.
  backend "local" {}

  # Providers necesarios para administrar la infraestructura local.
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }

    kind = {
      source  = "tehcyx/kind"
      version = "0.13.0"
    }
  }
}