#!/usr/bin/env bash

set -euo pipefail

# Obtener la ubicación del proyecto independientemente
# del directorio desde el que se ejecute el script.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TERRAFORM_DIR="${PROJECT_ROOT}/terraform"

# Recuperar la configuración real desde los outputs
# de Terraform, evitando duplicar nombres y puertos.
REGISTRY_NAME="$(terraform -chdir="$TERRAFORM_DIR" output -raw registry_container_name)"
REGISTRY_ADDRESS="$(terraform -chdir="$TERRAFORM_DIR" output -raw registry_address)"
CLUSTER_NAME="$(terraform -chdir="$TERRAFORM_DIR" output -raw cluster_name)"
CLUSTER_CONTEXT="$(terraform -chdir="$TERRAFORM_DIR" output -raw cluster_context)"

export KUBECONFIG
KUBECONFIG="$(terraform -chdir="$TERRAFORM_DIR" output -raw cluster_kubeconfig_path)"

KIND_NETWORK="kind"
REGISTRY_DIR="/etc/containerd/certs.d/${REGISTRY_ADDRESS}"

echo "=== CONFIGURACION DEL REGISTRY LOCAL ==="
echo "Registry: ${REGISTRY_NAME}"
echo "Direccion: ${REGISTRY_ADDRESS}"
echo "Cluster: ${CLUSTER_NAME}"
echo "Contexto: ${CLUSTER_CONTEXT}"

# Verificar que los componentes necesarios estén disponibles.
echo
echo "=== VALIDACION DE INFRAESTRUCTURA ==="

if [[ "$(docker inspect --format '{{.State.Running}}' "$REGISTRY_NAME")" != "true" ]]; then
    echo "ERROR: El Registry no se encuentra en ejecucion." >&2
    exit 1
fi

docker network inspect "$KIND_NETWORK" > /dev/null

kubectl --context "$CLUSTER_CONTEXT" wait \
    --for=condition=Ready \
    nodes --all \
    --timeout=120s

# Conectar el Registry a la red compartida con Kind.
# Si ya está conectado, no repetir la operación.
echo
echo "=== CONEXION A LA RED KIND ==="

if [[ "$(docker inspect --format '{{json .NetworkSettings.Networks.kind}}' "$REGISTRY_NAME")" == "null" ]]; then
    docker network connect "$KIND_NETWORK" "$REGISTRY_NAME"
    echo "Registry conectado a la red Kind."
else
    echo "Registry previamente conectado a la red Kind."
fi

# Configurar containerd en todos los nodos del clúster
# para resolver la dirección local del Registry.
echo
echo "=== CONFIGURACION DE CONTAINERD ==="

NODES="$(kind get nodes --name "$CLUSTER_NAME")"

if [[ -z "$NODES" ]]; then
    echo "ERROR: No se encontraron nodos Kubernetes." >&2
    exit 1
fi

while IFS= read -r NODE; do
    echo "Configurando nodo: ${NODE}"

    docker exec "$NODE" mkdir -p "$REGISTRY_DIR"

    printf '[host."http://%s:5000"]\n' "$REGISTRY_NAME" \
        | docker exec -i "$NODE" \
            cp /dev/stdin "${REGISTRY_DIR}/hosts.toml"

done <<< "$NODES"

# Publicar la información del Registry en Kubernetes.
# Este ConfigMap documenta su ubicación dentro del clúster.
echo
echo "=== REGISTRO DE CONFIGURACION EN KUBERNETES ==="

kubectl --context "$CLUSTER_CONTEXT" apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: local-registry-hosting
  namespace: kube-public
data:
  localRegistryHosting.v1: |
    host: "${REGISTRY_ADDRESS}"
    help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
EOF

echo
echo "Integracion del Registry local completada correctamente."