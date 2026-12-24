# Nombre del clúster creado.
output "cluster_name" {
  description = "Nombre del clúster Kubernetes."
  value       = kind_cluster.this.name
}

# Contexto utilizado por kubectl para identificar el clúster.
output "context_name" {
  description = "Contexto Kubernetes generado por Kind."
  value       = kind_cluster.this.context_name
}

# Ubicación del archivo de configuración de acceso.
output "kubeconfig_path" {
  description = "Ruta local del archivo kubeconfig."
  value       = kind_cluster.this.kubeconfig_path
}

# Dirección del servidor API de Kubernetes.
output "endpoint" {
  description = "Endpoint del API Server de Kubernetes."
  value       = kind_cluster.this.endpoint
}