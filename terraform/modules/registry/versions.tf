terraform {
  # El módulo administra recursos mediante el provider Docker.
  required_providers {
    docker = {
      source = "kreuzwerker/docker"
    }
  }
}