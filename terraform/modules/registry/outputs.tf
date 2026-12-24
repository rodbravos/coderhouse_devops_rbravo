# Identificación del contenedor administrado por Terraform.
output "container_name" {
  description = "Nombre del contenedor Docker Registry."
  value       = docker_container.registry.name
}

# Dirección utilizada desde el equipo anfitrión.
output "address" {
  description = "Dirección local del Docker Registry."
  value       = "localhost:${docker_container.registry.ports[0].external}"
}

# Nombre del volumen que almacena las imágenes publicadas.
output "volume_name" {
  description = "Nombre del volumen persistente del registry."
  value       = docker_volume.registry_data.name
}