#!/usr/bin/env bash
# Ejecuta y registra las pruebas de la Seccion IV.
source "$(dirname "$0")/lib.sh"

log "=== Seccion IV: sharding ==="

"$ROOT_DIR/scripts/iniciar-sharding.sh" | tee "$LOG_DIR/seccion-IV-00-inicializacion.txt"

log "Guardando sh.status()..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos \
  mongosh --quiet --eval 'sh.status()' | tee "$LOG_DIR/seccion-IV-00b-sh-status.txt"

"$ROOT_DIR/scripts/seed-ventas.sh"
"$ROOT_DIR/scripts/verificar-sharding.sh"

ok "Seccion IV completada."
