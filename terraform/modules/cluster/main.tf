# ==================================================
# CLÚSTER KUBERNETES LOCAL
# ==================================================

resource "kind_cluster" "this" {
  name            = var.cluster_name
  node_image      = var.node_image
  wait_for_ready  = true
  kubeconfig_path = var.kubeconfig_path

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    # Utilizar un único nodo para reducir el consumo
    # de recursos del laboratorio local.
    node {
      role = "control-plane"

      # Reservar el acceso HTTP para el futuro
      # Ingress Controller mediante un NodePort.
      extra_port_mappings {
        container_port = 30080
        host_port      = var.http_port
        listen_address = "127.0.0.1"
        protocol       = "TCP"
      }
    }
  }
}