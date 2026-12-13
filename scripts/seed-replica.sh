#!/usr/bin/env bash
# Inserta 30 recetas en el primario actual del replica set.
source "$(dirname "$0")/lib.sh"

log "Identificando dinamicamente el primario..."
PRIMARIO_HOST="$(obtener_primario_rs)"
[[ -n "$PRIMARIO_HOST" ]] || fail "No hay primario disponible en el replica set."
PRIMARIO_SVC="$(servicio_desde_host "$PRIMARIO_HOST")"
[[ -n "$PRIMARIO_SVC" ]] || fail "No se pudo mapear el host $PRIMARIO_HOST a un servicio."

ok "Primario: $PRIMARIO_HOST ($PRIMARIO_SVC)"
log "Insertando recetas de prueba en el primario..."
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$PRIMARIO_SVC" \
  mongosh --quiet /scripts/seed-replica.js

echo "$PRIMARIO_HOST" > "$LOG_DIR/seccion-III-primario-inicial.txt"
