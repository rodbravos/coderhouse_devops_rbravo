# Proyecto Final DevOps — Coderhouse

## Descripción

Proyecto integrador del curso de DevOps, orientado al diseño e implementación de un pipeline completo de integración y despliegue continuo (CI/CD), incorporando prácticas de DevSecOps, infraestructura como código, orquestación de contenedores, observabilidad y FinOps.

La infraestructura del proyecto será ejecutada localmente mediante Docker, sin depender de servicios de infraestructura cloud.

## Objetivos

- Automatizar la construcción y las pruebas de una aplicación web.
- Construir imágenes Docker optimizadas mediante multi-stage builds.
- Aprovisionar infraestructura local utilizando Terraform.
- Desplegar la aplicación sobre Kubernetes.
- Configurar servicios, Ingress y autoescalado.
- Integrar análisis de seguridad SAST y DAST.
- Implementar monitoreo mediante Prometheus y Grafana.
- Aplicar estrategias de optimización de recursos y FinOps.
- Documentar el proceso y sus evidencias de funcionamiento.

## Tecnologías

- Git y GitHub
- GitHub Actions
- Python y Flask
- Pytest
- Docker
- Terraform
- Kubernetes
- Kind
- Semgrep
- OWASP ZAP
- Prometheus
- Grafana

## Infraestructura como Código (IaC)

La infraestructura del proyecto se aprovisiona localmente mediante Terraform, utilizando Docker como plataforma de ejecución y Kind para crear un clúster Kubernetes.

### Componentes de infraestructura

- Docker Registry local para almacenar imágenes de la aplicación.
- Volumen Docker persistente para conservar las imágenes publicadas.
- Clúster Kubernetes de un nodo mediante Kind.
- Red Docker creada por Kind para la comunicación con el Registry.
- Script Bash para automatizar la integración entre el Registry
  y Kubernetes.

### Providers de Terraform

| Provider           | Versión | Propósito                   |
| ------------------ | ------- | --------------------------- |
| kreuzwerker/docker | 4.7.0   | Administrar recursos Docker |
| tehcyx/kind        | 0.13.0  | Aprovisionar Kubernetes     |

### Estructura de Terraform

La configuración se encuentra organizada en dos módulos reutilizables:

- `terraform/modules/registry`: administra la imagen, el contenedor y el volumen persistente del Docker Registry.
- `terraform/modules/cluster`: administra el clúster Kubernetes.

El módulo raíz define las variables, los providers y los outputs necesarios para integrar ambos componentes.

### Aprovisionamiento de infraestructura

Ejecutar los siguientes comandos desde la raíz del repositorio:

```bash
terraform -chdir=terraform init
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate
terraform -chdir=terraform plan -out=infrastructure.tfplan
terraform -chdir=terraform apply infrastructure.tfplan
```

Revisar el plan antes de aplicar los cambios.

Una vez aprovisionada la infraestructura, configurar la comunicación
entre el Registry y Kubernetes:

```bash
./scripts/configure-local-registry.sh
```

### Publicación de la imagen Docker

```bash
docker build -t coderhouse-devops:optimized .

REGISTRY="$(terraform -chdir=terraform output -raw registry_address)"

docker tag coderhouse-devops:optimized \
  "${REGISTRY}/coderhouse-devops:0.1.0"

docker push "${REGISTRY}/coderhouse-devops:0.1.0"
```

### Validación de infraestructura

```bash
terraform -chdir=terraform state list
terraform -chdir=terraform output

kind get clusters

export KUBECONFIG="$(terraform -chdir=terraform output -raw cluster_kubeconfig_path)"

kubectl get nodes
kubectl get pods -A

curl -fsS http://localhost:5001/v2/_catalog
```

### Puertos del laboratorio

| Componente                            | Puerto local           |
| ------------------------------------- | ---------------------- |
| Docker Registry                       | 5001                   |
| Acceso HTTP reservado para Kubernetes | 8088                   |
| Kubernetes API Server                 | Asignado dinámicamente |

Los servicios publicados se encuentran restringidos a localhost.

### Seguridad y persistencia

Los archivos de estado de Terraform, planes de ejecución y credenciales de Kubernetes se excluyen del control de versiones.

El Docker Registry utiliza un volumen persistente, cuya conservación fue validada mediante la recreación controlada del contenedor.

La comunicación HTTP sin TLS del Registry está limitada al contexto del laboratorio local y no está diseñada para producción.

### Eliminación de infraestructura

Terraform permite eliminar los recursos administrados mediante:

```bash
terraform -chdir=terraform destroy
```

Este comando elimina el clúster, el Registry y su volumen persistente, incluyendo las imágenes almacenadas en dicho volumen.

Debe ejecutarse únicamente cuando ya no se necesite la infraestructura.

## Estado del proyecto

En desarrollo.

La implementación se realizará de manera incremental, validando cada componente antes de su integración en el pipeline CI/CD.

## Autor

Rodrigo Bravo

Proyecto final del curso de DevOps — Coderhouse.
