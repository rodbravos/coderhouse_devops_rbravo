#!/usr/bin/env bash

# ============================================================
# ANALISIS DINAMICO DE SEGURIDAD - DAST
# ============================================================
#
# Ejecuta OWASP ZAP Baseline Scan sobre la aplicacion.
# Puede utilizarse manualmente o desde un pipeline CI/CD.
# ============================================================

set -euo pipefail

# Identificar la raiz del repositorio.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

cd "$PROJECT_ROOT"

# Fijar la imagen del analizador mediante su digest.
ZAP_IMAGE="zaproxy/zap-stable@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c"

# ============================================================
# CONFIGURACION DEL OBJETIVO
# ============================================================

# Limitar los objetivos a los entornos autorizados
# de nuestro laboratorio local.
if [[ "$#" -eq 0 ]]; then

    NETWORK="kind"
    TARGET="http://coderhouse-devops-control-plane:30080"
    REPORT_DIR="$PROJECT_ROOT/reports/zap/automated"
    MIN_URLS=10

elif [[ "$#" -eq 1 && "$1" == "--control" ]]; then

    NETWORK="coderhouse-devops-dast-test"
    TARGET="http://coderhouse-devops-dast-control:8000"
    REPORT_DIR="$PROJECT_ROOT/reports/zap/automated-control"
    MIN_URLS=5

else

    echo "Uso: $0 [--control]" >&2
    exit 3

fi

# ============================================================
# PREPARACION DEL ENTORNO
# ============================================================

mkdir -p "$REPORT_DIR"

# Eliminar reportes anteriores para evitar resultados
# obsoletos cuando una nueva ejecucion falla.
rm -f \
    "$REPORT_DIR/baseline.html" \
    "$REPORT_DIR/baseline.json" \
    "$REPORT_DIR/baseline.txt" \
    "$REPORT_DIR/preflight.txt" \
    "$REPORT_DIR/zap.yaml"

# Verificar los requisitos de ejecucion.
command -v docker >/dev/null || exit 3
command -v python3 >/dev/null || exit 3

docker info >/dev/null || exit 3

docker network inspect "$NETWORK" >/dev/null || exit 3

echo "=================================================="
echo "ANALISIS DAST - OWASP ZAP"
echo "=================================================="
echo "Objetivo: $TARGET"
echo "Red Docker: $NETWORK"
echo "Reportes: $REPORT_DIR"

# ============================================================
# VALIDACION PREVIA DE DISPONIBILIDAD
# ============================================================

echo
echo "=== VALIDACION DE ENDPOINTS ==="

# Comprobar la conectividad desde la misma red
# que utilizara el analizador de seguridad.
if ! docker run --rm \
    --network "$NETWORK" \
    --cpus=1 \
    --memory=1g \
    "$ZAP_IMAGE" \
    sh -ec '
        TARGET="$1"

        for ENDPOINT in \
            / \
            /health \
            /ready \
            /api/info \
            /static/css/styles.css \
            /robots.txt \
            /sitemap.xml
        do

            case "$ENDPOINT" in
                /robots.txt|/sitemap.xml)
                    EXPECTED=404
                    ;;
                *)
                    EXPECTED=200
                    ;;
            esac

            STATUS="$(curl --noproxy "*" \
                -sS \
                --max-time 15 \
                -o /dev/null \
                -w "%{http_code}" \
                "$TARGET$ENDPOINT")"

            echo "$ENDPOINT | HTTP $STATUS"

            if [ "$STATUS" != "$EXPECTED" ]; then
                echo "ERROR: Codigo HTTP inesperado." >&2
                exit 3
            fi

        done

        echo "OK: Todos los endpoints estan disponibles."
    ' sh "$TARGET" \
    2>&1 | tee "$REPORT_DIR/preflight.txt"
then
    echo "ERROR: La aplicacion no supero la validacion previa." >&2
    exit 3
fi

# ============================================================
# EJECUCION DE OWASP ZAP BASELINE SCAN
# ============================================================

echo
echo "=== EJECUCION DEL ANALISIS DAST ==="

# Capturar el codigo de salida de ZAP sin interrumpir
# la generacion y validacion posterior de los reportes.
set +e

docker run --rm \
    --network "$NETWORK" \
    --cpus=1 \
    --memory=1g \
    -v "$REPORT_DIR:/zap/wrk:rw" \
    "$ZAP_IMAGE" \
    zap-baseline.py \
    -t "$TARGET" \
    -m 1 \
    -T 10 \
    -r baseline.html \
    -J baseline.json \
    -z "-Xmx512m -silent" \
    2>&1 | tee "$REPORT_DIR/baseline.txt"

PIPE_RESULTS=("${PIPESTATUS[@]}")

set -e

SCAN_EXIT="${PIPE_RESULTS[0]}"
TEE_EXIT="${PIPE_RESULTS[1]}"

echo
echo "Codigo de salida de ZAP: $SCAN_EXIT"

# Verificar que el registro de ejecucion fue generado.
if [[ "$TEE_EXIT" -ne 0 ]]; then
    echo "ERROR: No fue posible guardar el registro." >&2
    exit 3
fi

# Los codigos 0, 1 y 2 corresponden a resultados
# del analisis. Los demas representan errores.
case "$SCAN_EXIT" in
    0|1|2)
        ;;
    *)
        echo "ERROR: Fallo durante la ejecucion de ZAP." >&2
        exit 3
        ;;
esac

# ============================================================
# VALIDACION DE REPORTES Y COBERTURA
# ============================================================

echo
echo "=== VALIDACION DE REPORTES ==="

if ! python3 - \
    "$REPORT_DIR" \
    "$TARGET" \
    "$SCAN_EXIT" \
    "$MIN_URLS" <<'PY'

import json
import re
import sys

from collections import Counter
from pathlib import Path

directory = Path(sys.argv[1])
target = sys.argv[2]
scan_exit = int(sys.argv[3])
minimum_urls = int(sys.argv[4])

# Verificar que todos los reportes existen.
for name in ("baseline.html", "baseline.json", "baseline.txt"):

    path = directory / name

    if not path.is_file() or path.stat().st_size == 0:
        sys.exit(f"ERROR: Reporte ausente o vacio: {name}")

# Recuperar los resultados estructurados.
with (directory / "baseline.json").open(
    encoding="utf-8"
) as file:
    report = json.load(file)

sites = report["site"]

# Verificar que el objetivo fue incluido en el reporte.
if not any(
    site.get("@name") == target
    for site in sites
):
    sys.exit("ERROR: El objetivo no aparece en el reporte.")

alerts = [
    alert
    for site in sites
    for alert in site["alerts"]
]

risks = Counter(
    str(alert["riskcode"])
    for alert in alerts
)

# Comprobar la cantidad minima de URLs exploradas.
log = (directory / "baseline.txt").read_text(
    encoding="utf-8"
)

match = re.search(r"Total of (\d+) URLs", log)

if not match:
    sys.exit("ERROR: No se pudo verificar la exploracion.")

total_urls = int(match.group(1))

if total_urls < minimum_urls:
    sys.exit("ERROR: Cobertura de exploracion insuficiente.")

print("Version:", report.get("@version"))
print("Objetivo:", target)
print("URLs exploradas:", total_urls)
print("Hallazgos:", len(alerts))
print("HIGH:", risks.get("3", 0))
print("MEDIUM:", risks.get("2", 0))
print("LOW:", risks.get("1", 0))
print("INFORMATIONAL:", risks.get("0", 0))

# Impedir que un resultado inconsistente permita
# continuar el pipeline.
if scan_exit == 0 and any(
    int(alert["riskcode"]) > 0
    for alert in alerts
):
    sys.exit("ERROR: Existen hallazgos con codigo exitoso.")

print("OK: Reportes y cobertura minima validados.")

PY
then
    echo "ERROR: Los reportes no superaron la validacion." >&2
    exit 3
fi

# ============================================================
# RESULTADO DEL SECURITY GATE
# ============================================================

echo
echo "=================================================="

case "$SCAN_EXIT" in

    0)
        echo "DAST APROBADO"
        ;;

    1)
        echo "DAST BLOQUEADO: HALLAZGOS FAIL"
        ;;

    2)
        echo "DAST BLOQUEADO: HALLAZGOS WARN"
        ;;

esac

echo "=================================================="
echo "Reportes disponibles en: $REPORT_DIR"

exit "$SCAN_EXIT"