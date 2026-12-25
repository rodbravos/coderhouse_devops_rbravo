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

## Despliegue de la aplicación en Kubernetes

La aplicación Flask se despliega mediante manifiestos YAML
en un clúster Kubernetes local, aprovisionado con Terraform
y Kind.

### Recursos Kubernetes

| Recurso            | Propósito                                       |
| ------------------ | ----------------------------------------------- |
| Namespace          | Organizar los recursos de la aplicación.        |
| Deployment         | Administrar el despliegue y las réplicas.       |
| ReplicaSet         | Mantener la cantidad deseada de Pods.           |
| Pod                | Ejecutar la aplicación Flask mediante Gunicorn. |
| Service            | Proporcionar acceso interno estable a los Pods. |
| Ingress            | Definir las reglas de acceso HTTP externo.      |
| Ingress Controller | Interpretar las reglas Ingress mediante NGINX.  |

### Estructura de manifiestos

```text
kubernetes/
├── namespace.yaml
├── deployment.yaml
├── service.yaml
├── ingress.yaml
├── hpa.yaml
├── ingress-controller/
│   └── kustomization.yaml
└── metrics-server/
    └── kustomization.yaml
```

Los manifiestos incluyen comentarios explicativos en español
para facilitar su comprensión y mantenimiento.

### Requisitos previos

- Infraestructura aprovisionada mediante Terraform.
- Integración del Registry local con Kubernetes configurada.
- Imagen `localhost:5001/coderhouse-devops:0.1.0` publicada.
- Clúster Kubernetes disponible.

### Desplegar la aplicación

Desde la raíz del repositorio, configurar el acceso al clúster:

```bash
export KUBECONFIG="$(terraform -chdir=terraform output -raw cluster_kubeconfig_path)"
```

Crear el Namespace, Deployment y Service:

```bash
kubectl apply -f kubernetes/namespace.yaml
kubectl apply -f kubernetes/deployment.yaml
kubectl apply -f kubernetes/service.yaml

kubectl rollout status deployment/devops-demo \
  -n devops-demo --timeout=120s
```

### Instalar el Ingress Controller

Se utiliza F5 NGINX Ingress Controller 5.8.2, en su edición de código abierto.

Kustomize permite adaptar los manifiestos oficiales a las características del laboratorio local.

```bash
kubectl apply -k kubernetes/ingress-controller

kubectl rollout status deployment/nginx-ingress \
  -n nginx-ingress --timeout=180s
```

Crear las reglas de acceso externo:

```bash
kubectl apply -f kubernetes/ingress.yaml
```

### Acceso a la aplicación

| Endpoint                       | Propósito                               |
| ------------------------------ | --------------------------------------- |
| http://localhost:8088/         | Página principal.                       |
| http://localhost:8088/health   | Estado de salud.                        |
| http://localhost:8088/ready    | Estado de disponibilidad.               |
| http://localhost:8088/api/info | Información de la aplicación y del Pod. |

### Administración de recursos

La cantidad de réplicas del Deployment es administrada automáticamente mediante Horizontal Pod Autoscaler (HPA),
con un mínimo de dos y un máximo de cuatro réplicas.

Cada contenedor dispone de los siguientes recursos:

| Recurso | Request | Limit |
| ------- | ------- | ----- |
| CPU     | 100m    | 300m  |
| Memoria | 128Mi   | 256Mi |

Estos valores permiten controlar el consumo de recursos y preparar la aplicación para el autoescalado horizontal.

### Comprobaciones de salud

Kubernetes utiliza dos comprobaciones HTTP:

- Liveness Probe: consulta `/health` para determinar si el contenedor continúa funcionando.
- Readiness Probe: consulta `/ready` para determinar si el Pod está preparado para recibir tráfico.

### Validación del despliegue

```bash
kubectl get deployments,replicasets,pods,services,ingress \
  -n devops-demo

kubectl get endpointslices -n devops-demo

kubectl get pods -n nginx-ingress

curl -fsS http://localhost:8088/health
curl -fsS http://localhost:8088/ready
curl -fsS http://localhost:8088/api/info
```

Se comprobó exitosamente la comunicación interna,
la distribución de solicitudes entre réplicas y
el acceso externo mediante Ingress.

### Consideraciones del laboratorio

El acceso HTTP está limitado al equipo anfitrión mediante el puerto 8088 publicado en localhost.

La redirección automática hacia HTTPS se desactiva mediante una anotación del Ingress, debido a que el laboratorio no utiliza certificados TLS.

Esta configuración está destinada exclusivamente al entorno académico local.

El clúster utiliza un único nodo, por lo que disponer de dos réplicas no proporciona alta disponibilidad frente a la caída del nodo completo.

## Autoescalado horizontal en Kubernetes

La aplicación utiliza Horizontal Pod Autoscaler (HPA) para ajustar automáticamente la cantidad de réplicas según la utilización de CPU.

### Metrics Server

Metrics Server recopila las métricas de CPU y memoria de los nodos y Pods del clúster Kubernetes.

Estas métricas permiten consultar el consumo de recursos mediante kubectl top y tomar decisiones de autoescalado.

Se utiliza Metrics Server 0.9.2, instalado mediante manifiestos oficiales y Kustomize.

### Instalación de Metrics Server

Desde la raíz del repositorio:

```bash
export KUBECONFIG="$(terraform -chdir=terraform output -raw cluster_kubeconfig_path)"

kubectl apply -k kubernetes/metrics-server

kubectl rollout status deployment/metrics-server \
  -n kube-system --timeout=180s
```

Validar la disponibilidad de las métricas:

```bash
kubectl get apiservice v1beta1.metrics.k8s.io

kubectl top nodes

kubectl top pods -n devops-demo
```

### Configuración del HPA

| Parámetro                              | Valor        |
| -------------------------------------- | ------------ |
| Deployment administrado                | devops-demo  |
| Réplicas mínimas                       | 2            |
| Réplicas máximas                       | 4            |
| Métrica                                | CPU          |
| Utilización objetivo                   | 50%          |
| CPU solicitada por contenedor          | 100m         |
| Ventana de estabilización de reducción | 300 segundos |

La utilización objetivo se calcula respecto al request de CPU definido en el Deployment.

La propiedad replicas no se declara en el manifiesto del Deployment para evitar interferir con las decisiones del controlador HPA durante futuros despliegues.

### Implementación del autoescalado

Con el Deployment y Metrics Server disponibles:

```bash
kubectl apply -f kubernetes/hpa.yaml

kubectl get hpa -n devops-demo

kubectl describe hpa devops-demo -n devops-demo
```

Para observar los cambios de réplicas:

```bash
kubectl get hpa -n devops-demo --watch
```

### Resultados de la prueba de carga

Se realizó una prueba HTTP concurrente utilizando la biblioteca estándar de Python, enviando solicitudes al endpoint /api/info mediante Ingress.

| Indicador               | Resultado       |
| ----------------------- | --------------- |
| Clientes concurrentes   | 8               |
| Duración real           | 120,03 segundos |
| Solicitudes totales     | 28.043          |
| Solicitudes exitosas    | 28.043          |
| Solicitudes fallidas    | 0               |
| Solicitudes por segundo | 233,64          |
| Tasa de éxito           | 100%            |

Durante la prueba se comprobó exitosamente el aumento automático de dos a cuatro réplicas y su posterior reducción a dos réplicas al disminuir la demanda.

Ambas operaciones fueron confirmadas mediante eventos SuccessfulRescale registrados por Kubernetes.

### Relación con FinOps

El autoescalado permite adaptar los recursos solicitados por la aplicación según la demanda.

| Recurso            | 2 réplicas | 4 réplicas |
| ------------------ | ---------- | ---------- |
| CPU solicitada     | 200m       | 400m       |
| Límite de CPU      | 600m       | 1200m      |
| Memoria solicitada | 256 MiB    | 512 MiB    |
| Límite de memoria  | 512 MiB    | 1024 MiB   |

La reducción de cuatro a dos réplicas disminuye en un
50% los recursos solicitados respecto a la escala máxima.

### Consideraciones del laboratorio

La instalación de Metrics Server utiliza la opción --kubelet-insecure-tls para permitir la recopilación de métricas en el clúster Kind local.

Esta excepción de seguridad está destinada únicamente al laboratorio académico y no debe utilizarse en producción.

## Estado del proyecto

En desarrollo.

La implementación se realizará de manera incremental, validando cada componente antes de su integración en el pipeline CI/CD.

## Autor

Rodrigo Bravo

Proyecto final del curso de DevOps — Coderhouse.
