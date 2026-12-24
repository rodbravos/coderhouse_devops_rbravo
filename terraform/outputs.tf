# Dirección utilizada para publicar imágenes Docker.
output "registry_address" {
  description = "Dirección del Docker Registry desde el equipo anfitrión."
  value       = module.registry.address
}

# Identificación del contenedor Registry.
output "registry_container_name" {
  description = "Nombre del contenedor Docker Registry."
  value       = module.registry.container_name
}

# Identificación del almacenamiento persistente.
output "registry_volume_name" {
  description = "Nombre del volumen persistente del registry."
  value       = module.registry.volume_name
}

# Nombre del clúster Kubernetes.
output "cluster_name" {
  description = "Nombre del clúster Kubernetes local."
  value       = module.cluster.cluster_name
}

# Contexto utilizado para operar el clúster mediante kubectl.
output "cluster_context" {
  description = "Contexto Kubernetes generado por Kind."
  value       = module.cluster.context_name
}

# Ubicación del archivo de configuración de acceso.
output "cluster_kubeconfig_path" {
  description = "Ruta del kubeconfig del clúster local."
  value       = module.cluster.kubeconfig_path
}

# Dirección del API Server de Kubernetes.
output "cluster_endpoint" {
  description = "Endpoint del servidor API de Kubernetes."
  value       = module.cluster.endpoint
}