# Nombre del clúster Kubernetes.
variable "cluster_name" {
  description = "Nombre del clúster administrado por Kind."
  type        = string
  nullable    = false
}

# Imagen utilizada para crear los nodos Kubernetes.
variable "node_image" {
  description = "Imagen Docker del nodo Kubernetes."
  type        = string
  nullable    = false
}

# Puerto HTTP publicado en el equipo anfitrión.
variable "http_port" {
  description = "Puerto externo para el acceso HTTP al clúster."
  type        = number
  nullable    = false
}

# Archivo local que contiene la configuración de acceso
# y las credenciales del clúster Kubernetes.
variable "kubeconfig_path" {
  description = "Ruta del archivo kubeconfig generado."
  type        = string
  nullable    = false
}