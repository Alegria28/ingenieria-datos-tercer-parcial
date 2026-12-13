#!/usr/bin/env bash
# Funciones compartidas por los scripts del laboratorio.
# No ejecutar directamente: se carga con "source".

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/evidencias/logs"
CAPTURAS_DIR="$ROOT_DIR/evidencias/capturas"

ESTUDIANTE="Eduardo Arturo Alegria Vela"
SLUG="eduardo"
PREFIJO="fb-edu"
PROYECTO_BASE="farmabajio-eduardo"

COMPOSE_STANDALONE="$ROOT_DIR/infraestructura/standalone/compose.yaml"
COMPOSE_RS="$ROOT_DIR/infraestructura/replica-set/compose.yaml"
COMPOSE_SHARD="$ROOT_DIR/infraestructura/sharding/compose.yaml"

PROYECTO_STANDALONE="${PROYECTO_BASE}-standalone"
PROYECTO_RS="${PROYECTO_BASE}-replica-set"
PROYECTO_SHARD="${PROYECTO_BASE}-sharding"

mkdir -p "$LOG_DIR" "$CAPTURAS_DIR"

log()  { printf '\n\033[1;34m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
ok()   { printf '\033[1;32m[OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[AVISO]\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

dc() {
  local proyecto="$1" archivo="$2"
  shift 2
  docker compose -p "$proyecto" -f "$archivo" "$@"
}

esperar_contenedor() {
  local nombre="$1" limite="${2:-90}" inicio=$SECONDS estado
  while :; do
    estado="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$nombre" 2>/dev/null || true)"
    if [[ "$estado" == "healthy" ]]; then
      ok "Contenedor $nombre disponible (healthy)."
      return 0
    fi
    if (( SECONDS - inicio >= limite )); then
      fail "El contenedor $nombre no estuvo disponible en ${limite}s (ultimo estado: ${estado:-inexistente})."
    fi
    sleep 1
  done
}

esperar_js() {
  # esperar_js <proyecto> <archivo> <servicio> <js> <descripcion> <limite>
  local proyecto="$1" archivo="$2" servicio="$3" js="$4" descripcion="$5" limite="${6:-120}"
  local inicio=$SECONDS
  until dc "$proyecto" "$archivo" exec -T "$servicio" mongosh --quiet --eval "$js" >/dev/null 2>&1; do
    if (( SECONDS - inicio >= limite )); then
      fail "Timeout esperando: $descripcion"
    fi
    sleep 1
  done
  ok "$descripcion"
}

obtener_primario_rs() {
  dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo2 mongosh --quiet \
    --eval 'const h = db.adminCommand({hello: 1}); print(h.primary || "")' 2>/dev/null \
    | tr -d '\r' | tail -n 1
}

servicio_desde_host() {
  case "$1" in
    rs1*|*rs1:27017*) echo "mongo1" ;;
    rs2*|*rs2:27017*) echo "mongo2" ;;
    rs3*|*rs3:27017*) echo "mongo3" ;;
    *) echo "" ;;
  esac
}

host_desde_servicio() {
  case "$1" in
    mongo1) echo "rs1" ;;
    mongo2) echo "rs2" ;;
    mongo3) echo "rs3" ;;
    *) echo "" ;;
  esac
}
