#!/usr/bin/env bash
# Ejecuta y registra las pruebas de la Seccion III.
source "$(dirname "$0")/lib.sh"

log "=== Seccion III: replica set ==="

"$ROOT_DIR/scripts/iniciar-replica.sh"

{
  echo "Fecha de ejecucion: $(date -Is)"
  echo "Estudiante: $ESTUDIANTE"
  echo
  echo "--- docker compose ps ---"
  dc "$PROYECTO_RS" "$COMPOSE_RS" ps
  echo
  echo "--- rs.status() ---"
  dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 \
    mongosh --quiet /scripts/estado-replica.js
} | tee "$LOG_DIR/seccion-III-01-estado-inicial.txt"

"$ROOT_DIR/scripts/seed-replica.sh" | tee "$LOG_DIR/seccion-III-01b-insercion-primario.txt"
"$ROOT_DIR/scripts/probar-replicacion.sh"

# La prueba de failover reinicia el nodo detenido y deja evidencia propia.
"$ROOT_DIR/scripts/probar-failover.sh"

ok "Seccion III completada. Evidencias en $LOG_DIR/seccion-III-*.txt|json"
