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

## Ejecución local y pruebas automatizadas

### Requisitos previos

- Git.
- Docker en ejecución.
- Terraform, Kind y kubectl para el despliegue
  en Kubernetes.

### Ejecución local de la aplicación

Desde la raíz del repositorio, construir y ejecutar
la aplicación mediante Docker, sin necesidad
de iniciar Kubernetes:

```bash
docker build -t coderhouse-devops:optimized .

docker run --rm \
  --name coderhouse-devops-local \
  -p 127.0.0.1:8089:8000 \
  coderhouse-devops:optimized
```

La aplicación estará disponible en
http://localhost:8089.

Para detener el contenedor, utilizar Ctrl+C.

### Pruebas automatizadas

Ejecutar las pruebas en un contenedor independiente
con Python 3.13:

```bash
docker run --rm \
  -v "$(pwd):/workspace:ro" \
  -w /workspace \
  -e PYTHONDONTWRITEBYTECODE=1 \
  python:3.13-slim \
  sh -ec 'pip install --no-cache-dir -r requirements-dev.txt; python -m pytest -v -p no:cacheprovider'
```

El resultado esperado es de 21 pruebas exitosas.

---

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
  "${REGISTRY}/coderhouse-devops:0.1.0-security.1"

docker push "${REGISTRY}/coderhouse-devops:0.1.0-security.1"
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
- Imagen `localhost:5001/coderhouse-devops:0.1.0-security.1` publicada.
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

## Monitoreo y observabilidad

El proyecto incorpora una solución de monitoreo mediante Prometheus y Grafana, desplegada dentro del clúster Kubernetes local.

La solución permite recopilar, consultar y visualizar métricas de consumo de recursos, observar el comportamiento del autoescalado horizontal y generar alertas ante condiciones de consumo elevado de CPU.

### Componentes

| Componente     | Versión              | Responsabilidad                                      |
| -------------- | -------------------- | ---------------------------------------------------- |
| Prometheus     | 3.13.7               | Recopilación, almacenamiento y consulta de métricas  |
| Grafana        | 13.4.1               | Visualización de métricas y evaluación de alertas    |
| Metrics Server | 0.9.2                | Métricas de recursos utilizadas por Kubernetes y HPA |
| Kustomize      | Integrado en kubectl | Generación y aprovisionamiento de configuraciones    |

Prometheus y Grafana se ejecutan dentro del namespace `monitoring`, mientras que Metrics Server se ejecuta en el namespace `kube-system`.

### Estructura de archivos

```text
kubernetes/
└── monitoring/
    ├── namespace.yaml
    ├── prometheus/
    │   ├── configmap.yaml
    │   ├── deployment.yaml
    │   ├── rbac.yaml
    │   └── service.yaml
    └── grafana/
        ├── configmap.yaml
        ├── deployment.yaml
        ├── kustomization.yaml
        ├── service.yaml
        ├── dashboards/
        │   └── devops-demo-monitoring.json
        ├── provisioning/
        │   └── dashboards.yaml
        └── alerting/
            └── devops-demo-evaluation.yaml
```

### Instalación de Prometheus

Configurar el acceso al clúster Kubernetes local:

```bash
export KUBECONFIG="$(pwd)/terraform/kubeconfig"
```

Crear el namespace de monitoreo:

```bash
kubectl apply -f kubernetes/monitoring/namespace.yaml
```

Desplegar Prometheus:

```bash
kubectl apply -f kubernetes/monitoring/prometheus/

kubectl rollout status \
  deployment/prometheus \
  -n monitoring \
  --timeout=420s
```

Habilitar el acceso local mediante port-forward:

```bash
kubectl port-forward \
  -n monitoring \
  service/prometheus 9090:9090
```

Interfaz web:

- http://localhost:9090

### Recopilación de métricas

Prometheus recopila métricas cada 15 segundos desde dos targets:

- `prometheus`: métricas internas del servidor Prometheus.
- `kubernetes-resources`: métricas de recursos expuestas por el Kubelet.

El acceso a las métricas de Kubernetes se realiza mediante una Service Account y permisos RBAC definidos en los manifiestos del proyecto.

### Instalación de Grafana

Antes de desplegar Grafana, generar las credenciales administrativas mediante un Secret de Kubernetes, únicamente si todavía no existe:

```bash
(
  set -e

  if ! kubectl get secret grafana-admin \
    -n monitoring > /dev/null 2>&1; then

    GRAFANA_PASSWORD="$(openssl rand -hex 24)"

    kubectl create secret generic grafana-admin \
      -n monitoring \
      --from-literal=admin-user=admin \
      --from-literal=admin-password="$GRAFANA_PASSWORD"

    unset GRAFANA_PASSWORD
  fi
)
```

Las credenciales administrativas no se almacenan en el repositorio Git.

Desplegar Grafana mediante Kustomize:

```bash
kubectl apply -k kubernetes/monitoring/grafana

kubectl rollout status \
  deployment/grafana \
  -n monitoring \
  --timeout=420s
```

Habilitar el acceso local en una terminal independiente:

```bash
kubectl port-forward \
  -n monitoring \
  service/grafana 3000:3000
```

Interfaz web:

- http://localhost:3000

Grafana utiliza una fuente de datos Prometheus aprovisionada automáticamente mediante un ConfigMap.

La comunicación entre Grafana y Prometheus se realiza mediante el Service interno de Kubernetes:

```text
http://prometheus.monitoring.svc.cluster.local:9090
```

### Dashboard de monitoreo

El dashboard `DevOps Demo App — Monitoring` permite visualizar las
siguientes métricas:

| Panel               | Descripción                                    |
| ------------------- | ---------------------------------------------- |
| Targets disponibles | Porcentaje de targets recopilados exitosamente |
| Pods monitorizados  | Cantidad de Pods con métricas de recursos      |
| CPU por Pod         | Consumo individual de CPU en millicores        |
| Memoria por Pod     | Consumo individual de memoria en MiB           |
| CPU total           | Consumo agregado de CPU de la aplicación       |
| Memoria total       | Consumo agregado de memoria de la aplicación   |

El dashboard se encuentra versionado en formato JSON Classic y se aprovisiona automáticamente mediante ConfigMaps y Kustomize.

- Actualización automática: 30 segundos.
- Intervalo de visualización predeterminado: últimos 15 minutos.
- Fuente de datos: Prometheus.
- Namespace monitorizado: `devops-demo`.

El repositorio Git constituye la fuente de verdad de la configuración del dashboard.

### Grafana Alerting

Se implementó una regla de alerta administrada por Grafana para detectar consumo elevado de CPU en los Pods de la aplicación.

| Parámetro               | Configuración                          |
| ----------------------- | -------------------------------------- |
| Nombre                  | DevOps Demo — CPU elevada              |
| Grupo de evaluación     | devops-demo-evaluation                 |
| Umbral                  | Superior a 100 millicores de CPU total |
| Intervalo de evaluación | 30 segundos                            |
| Período pendiente       | 1 minuto                               |
| Severidad               | warning                                |
| Entorno                 | local                                  |
| Aplicación              | devops-demo                            |

La consulta PromQL utilizada por la alerta es:

```promql
sum(
  rate(
    pod_cpu_usage_seconds_total{
      job="kubernetes-resources",
      namespace="devops-demo"
    }[2m]
  )
) * 1000
```

La regla permite identificar las siguientes transiciones:

- Normal: el consumo permanece bajo el umbral.
- Pending: el consumo supera el umbral durante el período de evaluación.
- Firing: el consumo supera el umbral durante el período pendiente configurado.
- Normal: recuperación posterior a la reducción del consumo.

La configuración de alertas se encuentra versionada en YAML y se aprovisiona automáticamente durante el despliegue de Grafana.

La validación se realiza dentro de Grafana, sin configurar servicios externos de notificación.

### Prueba de carga y validación

Se realizó una prueba de carga HTTP sobre el endpoint `/api/info` utilizando Python y ocho clientes concurrentes.

| Indicador                        |       Resultado |
| -------------------------------- | --------------: |
| Duración configurada             |    180 segundos |
| Duración efectiva                | 180,17 segundos |
| Solicitudes realizadas           |          40.120 |
| Solicitudes exitosas             |          40.120 |
| Solicitudes fallidas             |               0 |
| Porcentaje de éxito              |           100 % |
| Solicitudes exitosas por segundo |          222,68 |
| Máximo de réplicas observado     |               4 |

Durante las pruebas se verificó el incremento del consumo de CPU, la creación de réplicas mediante HPA, la visualización de métricas en Grafana y la activación de la regla de alerta.

Posteriormente, se comprobó la recuperación del estado de alerta y la reducción de réplicas mediante el autoescalado horizontal.

### Estabilidad de los componentes

Prometheus y Grafana incorporan tres mecanismos de comprobación de estado administrados por Kubernetes:

- Startup Probe: permite completar la inicialización del servicio antes de habilitar las demás comprobaciones.
- Readiness Probe: determina si el contenedor está preparado para recibir tráfico.
- Liveness Probe: permite detectar fallos persistentes y reiniciar el contenedor cuando corresponde.

Los tiempos de comprobación fueron ajustados después de identificar reinicios asociados a fallos de las sondas en el entorno local.

Durante la validación posterior a los ajustes, ambos componentes se encontraban operativos y sin reinicios en sus nuevos Pods.

### Consideraciones y limitaciones

La solución está orientada a un laboratorio académico ejecutado localmente mediante Docker, Terraform y Kind.

- Prometheus utiliza una retención temporal de métricas de 24 horas.
- Prometheus y Grafana utilizan almacenamiento efímero mediante volúmenes `emptyDir`.
- Los datos locales se conservan durante reinicios del contenedor dentro del mismo Pod, pero pueden perderse al reemplazar el Pod.
- Los dashboards, fuentes de datos y alertas pueden reconstruirse mediante los archivos versionados en Git.
- El acceso a las interfaces de monitoreo se realiza mediante port-forward local.
- No se utilizan servicios de monitoreo en la nube.
- No se implementa alta disponibilidad del sistema de monitoreo.
- Las notificaciones externas de alertas quedan fuera del alcance del laboratorio.
- Las métricas recopiladas corresponden al consumo de recursos y al estado de los targets, no a métricas funcionales completas de la aplicación Flask.

En un entorno productivo sería necesario evaluar almacenamiento persistente, mayor disponibilidad, seguridad de las comunicaciones, gestión centralizada de secretos y servicios de notificación.

## Seguridad - DevSecOps

Para incorporar controles de seguridad al proyecto se utilizaron dos herramientas:

- **Semgrep (SAST):** análisis estático del código de la aplicación y de los archivos de infraestructura.
- **OWASP ZAP (DAST):** análisis dinámico de seguridad sobre la aplicación desplegada.

Ambas herramientas se ejecutan mediante contenedores Docker, sin necesidad de instalarlas directamente en el equipo.

### Análisis SAST

Para ejecutar el análisis:

```bash
./scripts/run-sast.sh
```

Durante esta etapa se analizaron los archivos Python, las plantillas HTML, los Dockerfiles y las configuraciones de Terraform y Kubernetes.

Se aplicaron mejoras de seguridad relacionadas con:

- Ejecución de contenedores mediante usuarios no privilegiados.
- Sistemas de archivos raíz de solo lectura.
- Restricción de la escalación de privilegios.
- Uso de volúmenes autorizados para archivos temporales y datos.

El análisis final obtuvo los siguientes resultados:

| Análisis                 | Archivos | Hallazgos |
| ------------------------ | -------: | --------: |
| Aplicación               |        3 |         0 |
| Infraestructura          |       33 |         0 |
| Dockerfile de referencia |        1 |         0 |
| Total                    |       37 |         0 |

Los reportes se generan en `reports/semgrep/automated/`.

### Análisis DAST

Para ejecutar el análisis sobre la aplicación desplegada en Kubernetes:

```bash
./scripts/run-dast.sh
```

El análisis inicial de OWASP ZAP identificó cuatro hallazgos relacionados con las cabeceras HTTP.

Se implementaron las siguientes correcciones:

- Content-Security-Policy (CSP).
- X-Frame-Options.
- X-Content-Type-Options.
- Ocultamiento de la versión de NGINX.

Después de aplicar las correcciones, se construyó y desplegó una nueva imagen Docker con la etiqueta `0.1.0-security.1`.

| Indicador                 | Antes | Después |
| ------------------------- | ----: | ------: |
| Hallazgos de riesgo alto  |     0 |       0 |
| Hallazgos de riesgo medio |     2 |       0 |
| Hallazgos de riesgo bajo  |     2 |       0 |
| Total de hallazgos        |     4 |       0 |
| URLs reportadas           |    10 |      10 |

Los reportes se generan en `reports/zap/automated/`.

### Análisis activo complementario

También se realizó un Full Scan de OWASP ZAP con recursos y duración limitados.

Se identificaron dos observaciones:

- HTTP Only Site: riesgo asociado al uso de HTTP en el laboratorio local.
- User Agent Fuzzer: diferencias de contenido asociadas al hostname de los Pods.

Mediante pruebas adicionales se comprobó que las diferencias de contenido correspondían al hostname del Pod que atendía cada solicitud.

El uso de HTTP se mantiene exclusivamente para este entorno de aprendizaje. Una implementación productiva deberá utilizar HTTPS.

Los resultados obtenidos no garantizan la ausencia de otras vulnerabilidades fuera del alcance de los análisis realizados.

### Controles de seguridad automatizados

Los scripts SAST y DAST permiten incorporar controles bloqueantes al pipeline CI/CD.

El script DAST utiliza los siguientes códigos de salida:

| Escenario                                     | Código de salida |
| --------------------------------------------- | ---------------: |
| Análisis exitoso sin advertencias             |                0 |
| Hallazgos clasificados como FAIL              |                1 |
| Hallazgos clasificados como WARN              |                2 |
| Error de ejecución o aplicación no disponible |                3 |

Cualquier código distinto de cero impedirá continuar normalmente con el pipeline.

Se comprobaron experimentalmente los escenarios correspondientes a los códigos 0, 2 y 3.

Los reportes generados se excluyen del repositorio mediante `.gitignore`.

---

## Pipeline CI/CD

Para automatizar las pruebas, los análisis de seguridad y el despliegue de la aplicación se utilizó GitHub Actions.

El pipeline se encuentra definido en el archivo `.github/workflows/ci-cd.yml`.

### Runner local

Debido a que la infraestructura del proyecto funciona localmente, se configuró un self-hosted runner en el equipo de desarrollo.

| Configuración          | Valor                 |
| ---------------------- | --------------------- |
| Nombre                 | coderhouse-devops-mac |
| Sistema operativo      | macOS                 |
| Arquitectura           | ARM64                 |
| Etiqueta personalizada | coderhouse-devops     |

El runner permite ejecutar los comandos de Docker, Terraform y Kubernetes directamente en el equipo, sin aprovisionar infraestructura en la nube.

Durante el desarrollo, el runner se ejecutó localmente y el repositorio se mantuvo privado.

Una vez finalizadas las validaciones del proyecto, se deshabilitó el workflow y se desvinculó el runner como medida de seguridad para la entrega académica.

Se conservaron la definición del pipeline y el historial de ejecuciones como evidencias de funcionamiento.

Para reproducir el pipeline, será necesario configurar un self-hosted runner en un entorno de confianza y habilitar nuevamente el workflow.

### Etapas del pipeline

| Etapa                  | Herramienta     | Propósito                                        |
| ---------------------- | --------------- | ------------------------------------------------ |
| Validación del entorno | Bash            | Comprobar las herramientas disponibles           |
| Pruebas automatizadas  | Pytest          | Validar el funcionamiento de Flask               |
| Análisis SAST          | Semgrep         | Detectar problemas de seguridad en el código     |
| Infraestructura        | Terraform       | Validar el estado de la infraestructura          |
| Construcción           | Docker          | Generar la imagen optimizada                     |
| Publicación            | Docker Registry | Almacenar la imagen localmente                   |
| Despliegue             | Kubernetes      | Actualizar la aplicación                         |
| Análisis DAST          | OWASP ZAP       | Evaluar la seguridad de la aplicación desplegada |

Cuando el workflow está habilitado, el pipeline se ejecuta automáticamente mediante push a las ramas configuradas.

### Versionamiento de imágenes

Cada imagen construida por el pipeline utiliza el SHA del commit como etiqueta.

Esto permite identificar qué versión del código fuente fue utilizada para construir y desplegar la aplicación.

El manifiesto de Deployment se adapta temporalmente durante la ejecución del pipeline, sin modificar el archivo original del repositorio.

### Estado de Terraform

El runner utiliza el estado local existente de Terraform y el kubeconfig del entorno de desarrollo.

Estos archivos no se almacenan en GitHub.

Como medida de protección, el pipeline se detiene si Terraform detecta cambios pendientes en la infraestructura. El aprovisionamiento inicial se realiza manualmente siguiendo las instrucciones de este README.

### Resultados obtenidos

| Ejecución | Alcance                       | Duración | Resultado |
| --------- | ----------------------------- | -------- | --------- |
| 2         | Pruebas automatizadas y SAST  | 1m 16s   | Exitoso   |
| 3         | CI e integración de Terraform | 1m 35s   | Exitoso   |
| 4         | Pipeline CI/CD completo       | 2m 27s   | Exitoso   |

En la ejecución completa se obtuvo:

- 21 pruebas automatizadas exitosas.
- Análisis SAST sin hallazgos.
- Infraestructura existente validada sin modificaciones.
- Imagen Docker construida y publicada correctamente.
- Despliegue exitoso en Kubernetes.
- Aplicación disponible y operativa.
- Análisis DAST Baseline con 62 reglas PASS y cero hallazgos.

Los reportes de seguridad se generan en el directorio de trabajo del runner.

### Consideraciones

Los análisis SAST y DAST funcionan como controles bloqueantes del pipeline.

Si el análisis DAST detecta problemas, la ejecución finaliza con error. No se implementó un mecanismo de reversión automática del despliegue.

La infraestructura y el monitoreo se aprovisionan inicialmente de manera manual. El pipeline automatiza la actualización y validación de la aplicación sobre este entorno local.

---

## Optimización de recursos - FinOps

Para aplicar los conceptos de FinOps se consideró la optimización de los recursos disponibles, evitando el aprovisionamiento de infraestructura innecesaria.

El proyecto funciona sobre un equipo con 8 GiB de memoria RAM y 8 núcleos de CPU, con aproximadamente 3,825 GiB de memoria disponible para Docker.

### Optimización de imágenes Docker

Se comparó una imagen de referencia con una imagen optimizada mediante un Dockerfile multi-stage.

| Imagen     |    Tamaño |
| ---------- | --------: |
| Referencia | 249,38 MB |
| Optimizada | 229,83 MB |
| Diferencia |  19,55 MB |
| Reducción  |    7,84 % |

La imagen optimizada excluye las dependencias utilizadas exclusivamente durante el desarrollo y las pruebas.

También se aprovechó la caché de Docker para reutilizar capas durante las construcciones del pipeline CI/CD.

### Optimización de recursos en Kubernetes

Se configuraron solicitudes y límites de CPU y memoria para los contenedores de la aplicación.

| Recurso            | Por Pod |
| ------------------ | ------: |
| CPU solicitada     |    100m |
| CPU límite         |    300m |
| Memoria solicitada | 128 MiB |
| Memoria límite     | 256 MiB |

El Horizontal Pod Autoscaler permite ajustar la cantidad de réplicas entre 2 y 4, según la utilización de CPU.

Reducir de cuatro a dos réplicas disminuye en un 50 % los recursos solicitados por la aplicación, evitando mantener capacidad adicional cuando no resulta necesaria.

### Medición de recursos

Durante una medición del entorno local se obtuvieron los siguientes resultados:

| Componente                | Memoria utilizada |
| ------------------------- | ----------------: |
| Nodo Kubernetes           |         1,369 GiB |
| Registry local            |         23,02 MiB |
| Aplicación Flask (4 Pods) |           242 MiB |

Los cuatro Pods de Flask registraron un consumo total de CPU de 61m.

Esta medición se realizó con Prometheus y Grafana detenidos, sin generar carga adicional.

El consumo de los Pods forma parte del consumo del nodo Kubernetes, por lo que estos valores no deben sumarse directamente.

### Eficiencia del pipeline CI/CD

Las ejecuciones completas del pipeline registraron duraciones de 2 minutos y 27 segundos, 3 minutos y 44 segundos, y 3 minutos y 57 segundos.

Se reutilizó la infraestructura existente mediante Terraform, evitando aprovisionamientos duplicados.

Los análisis de seguridad con Semgrep y OWASP ZAP se ejecutaron con restricciones de CPU y memoria para controlar su consumo de recursos.

### Consideraciones económicas y limitaciones

La infraestructura se ejecuta localmente mediante Docker y Kind, sin contratar servidores, servicios Kubernetes administrados ni registros de imágenes externos.

El uso de un runner local permite aprovechar los recursos disponibles en el equipo de desarrollo.

No se calcularon ahorros monetarios, debido a que no se dispone de mediciones de consumo eléctrico ni de una facturación de infraestructura cloud.

Durante el desarrollo se observaron limitaciones de rendimiento y reinicios ocasionales de algunos componentes del clúster. Estas situaciones evidencian la importancia de ajustar la infraestructura a la capacidad disponible.

---

## Validación integral

Una vez completada la implementación, se verificó el funcionamiento conjunto de los componentes del proyecto.

| Componente                | Resultado                          |
| ------------------------- | ---------------------------------- |
| Infraestructura Terraform | 4 recursos administrados           |
| Registry local            | Operativo                          |
| Kubernetes                | Nodo disponible                    |
| Aplicación Flask          | Operativa                          |
| Service e Ingress         | Operativos                         |
| Autoescalado HPA          | Operativo                          |
| Prometheus                | 2 targets disponibles              |
| Grafana                   | Dashboard con 6 paneles operativos |
| Pipeline CI/CD            | Ejecución exitosa sobre main       |
| Pruebas automatizadas     | 21 pruebas exitosas                |
| SAST                      | Sin hallazgos finales              |
| DAST Baseline             | 62 reglas PASS y cero hallazgos    |

La aplicación respondió correctamente a las solicitudes realizadas sobre los endpoints `/health`, `/ready` y `/api/info`.

Durante la validación se mantuvieron activos Prometheus y Grafana, comprobando la disponibilidad de las métricas de CPU y memoria.

Se observaron reinicios ocasionales de algunos Pods durante el desarrollo, aunque los componentes se encontraban operativos al finalizar la validación.

Los resultados corresponden a un laboratorio académico local y no constituyen una certificación de seguridad ni de disponibilidad productiva.

---

## Estado del proyecto

Proyecto final integrador completado.

Se implementaron y validaron los componentes de contenedorización, infraestructura como código, orquestación, autoescalado, monitoreo, seguridad, automatización CI/CD y optimización de recursos.

La infraestructura funciona localmente mediante Docker y Kubernetes (Kind), sin requerir servicios de infraestructura en la nube.

## Autor

Rodrigo Bravo

Proyecto final del curso de DevOps — Coderhouse.
