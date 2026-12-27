#!/usr/bin/env bash

# ============================================================
# ANALISIS ESTATICO DE SEGURIDAD - SAST
# ============================================================
#
# Ejecuta los analisis de seguridad mediante Semgrep.
# Puede utilizarse manualmente o desde un pipeline CI/CD.
# ============================================================

set -euo pipefail

# Ubicar la raiz del repositorio independientemente
# del directorio desde el que se ejecute el script.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

cd "$PROJECT_ROOT"

# Fijar la imagen del analizador mediante su digest.
SEMGREP_IMAGE="semgrep/semgrep@sha256:2408c330d17e5454690bb878ecbe48161ca20dca131c763128f0dc4b01e27d40"

# Almacenar los reportes fuera del contenido versionado.
REPORT_DIR="$PROJECT_ROOT/reports/semgrep/automated"

mkdir -p "$REPORT_DIR"

# Eliminar los reportes de ejecuciones anteriores.
# Evitar que un analisis interrumpido conserve resultados
# obsoletos de etapas que no fueron ejecutadas.
for NAME in \
    semgrep-application \
    semgrep-infrastructure \
    semgrep-dockerfile-baseline
do
    rm -f \
        "$REPORT_DIR/$NAME.json" \
        "$REPORT_DIR/$NAME.txt"
done

# Verificar los requisitos de ejecucion.
command -v docker >/dev/null
command -v python3 >/dev/null
docker info >/dev/null

# ============================================================
# PREPARACION DEL ENTORNO TEMPORAL
# ============================================================

WORK_DIR="$(mktemp -d)"

# Eliminar los archivos temporales al finalizar.
trap 'rm -rf "$WORK_DIR"' EXIT

SCAN_DIR="$WORK_DIR/source"
BASELINE_DIR="$WORK_DIR/baseline"

mkdir -p "$SCAN_DIR" "$BASELINE_DIR"

# Obtener exclusivamente los archivos versionados
# correspondientes al alcance del analisis.
git ls-files -z -- \
    app \
    Dockerfile \
    Dockerfile.baseline \
    terraform \
    kubernetes \
    > "$WORK_DIR/tracked-files"

# Copiar las versiones actuales de los archivos.
# Esto permite analizar modificaciones aun no confirmadas.
while IFS= read -r -d '' FILE; do

    # Rechazar archivos ausentes o enlaces simbolicos.
    if [[ ! -f "$FILE" || -L "$FILE" ]]; then
        echo "ERROR: Archivo no disponible o no permitido: $FILE" >&2
        exit 2
    fi

    mkdir -p "$(dirname "$SCAN_DIR/$FILE")"

    cp "$FILE" "$SCAN_DIR/$FILE"

done < "$WORK_DIR/tracked-files"

# Preparar el Dockerfile de referencia utilizando
# un nombre reconocido por Semgrep.
cp "$SCAN_DIR/Dockerfile.baseline" \
    "$BASELINE_DIR/Dockerfile"

cmp "$SCAN_DIR/Dockerfile.baseline" \
    "$BASELINE_DIR/Dockerfile"

# ============================================================
# FUNCION DE ANALISIS
# ============================================================

run_scan() {

    local NAME="$1"
    local SOURCE="$2"
    local REQUIRED_TARGETS="$3"

    shift 3

    echo
    echo "=================================================="
    echo "ANALISIS SAST: $NAME"
    echo "=================================================="

    # Evitar reutilizar un reporte JSON anterior
    # si la ejecucion actual falla.
    rm -f "$REPORT_DIR/$NAME.json"

    # Ejecutar Semgrep con recursos limitados.
    # Cualquier hallazgo o error detiene el script.
    docker run --rm \
        --cpus=1 \
        --memory=1g \
        -v "$SOURCE:/src:ro" \
        -v "$REPORT_DIR:/reports" \
        -w /src \
        "$SEMGREP_IMAGE" \
        semgrep scan \
        --metrics=off \
        --jobs=1 \
        --strict \
        --error \
        --verbose \
        --json-output="/reports/$NAME.json" \
        "$@" \
        2>&1 | tee "$REPORT_DIR/$NAME.txt"

    # Verificar el reporte y la cobertura minima esperada.
    python3 - "$REPORT_DIR/$NAME.json" "$REQUIRED_TARGETS" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
    report = json.load(file)

findings = report.get("results", [])
errors = report.get("errors", [])
scanned = set(report.get("paths", {}).get("scanned", []))
required = set(sys.argv[2].split(","))

missing = required - scanned

print()
print("Version:", report.get("version"))
print("Archivos analizados:", len(scanned))
print("Hallazgos:", len(findings))
print("Errores:", len(errors))

if errors or findings or missing:
    print("ERROR: El analisis no cumple los criterios de aprobacion.")

    if missing:
        print("Archivos requeridos no analizados:", sorted(missing))

    sys.exit(2)

print("OK: Analisis y cobertura minima validados.")
PY
}

# ============================================================
# ANALISIS DE LA APLICACION
# ============================================================

run_scan \
    "semgrep-application" \
    "$SCAN_DIR" \
    "app/__init__.py,app/routes.py,app/templates/index.html" \
    --config p/python \
    --config p/minusworld.flask-xss \
    app

# ============================================================
# ANALISIS DE INFRAESTRUCTURA
# ============================================================

run_scan \
    "semgrep-infrastructure" \
    "$SCAN_DIR" \
    "Dockerfile,terraform/main.tf,kubernetes/deployment.yaml,kubernetes/monitoring/grafana/deployment.yaml,kubernetes/monitoring/prometheus/deployment.yaml" \
    --config p/dockerfile \
    --config p/terraform \
    --config p/kubernetes \
    Dockerfile \
    terraform \
    kubernetes

# ============================================================
# ANALISIS DEL DOCKERFILE DE REFERENCIA
# ============================================================

run_scan \
    "semgrep-dockerfile-baseline" \
    "$BASELINE_DIR" \
    "Dockerfile" \
    --config p/dockerfile \
    Dockerfile

# ============================================================
# RESULTADO FINAL
# ============================================================

echo
echo "=================================================="
echo "TODOS LOS ANALISIS SAST FUERON EXITOSOS"
echo "=================================================="
echo "Reportes disponibles en: $REPORT_DIR"