# ==================================================
# MÓDULO DOCKER REGISTRY
# ==================================================

# Aprovisionar el servicio local encargado de almacenar
# y distribuir las imágenes Docker de la aplicación.
module "registry" {
  source = "./modules/registry"

  registry_name = var.registry_name
  registry_port = var.registry_port
}

# ==================================================
# MÓDULO KUBERNETES
# ==================================================

# Aprovisionar un clúster Kubernetes local mediante Kind.
module "cluster" {
  source = "./modules/cluster"

  cluster_name    = var.cluster_name
  node_image      = var.cluster_node_image
  http_port       = var.cluster_http_port
  kubeconfig_path = abspath(coalesce(var.cluster_kubeconfig_path, "${path.root}/kubeconfig"))
}