#!/usr/bin/env bash
# Genera e inserta 50,000 ventas a traves de mongos.
source "$(dirname "$0")/lib.sh"

log "Insertando 50,000 ventas por mongos..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos \
  mongosh --quiet /scripts/gen-ventas.js | tee "$LOG_DIR/seccion-IV-01-insercion-ventas.txt"

log "Esperando a que el balanceador termine una posible ronda..."
inicio=$SECONDS
while :; do
  en_ronda="$(dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos mongosh --quiet \
    --eval 'const b = db.adminCommand({balancerStatus: 1}); print(b.inBalancerRound ? "1" : "0")' 2>/dev/null \
    | tr -d '\r' | tail -n 1)"
  [[ "$en_ronda" == "0" ]] && break
  if (( SECONDS - inicio >= 180 )); then
    warn "El balanceador sigue en ronda despues de 180 s; se registra el estado actual."
    break
  fi
  sleep 2
done
ok "Balanceador sin ronda activa (o tiempo de espera agotado)."

ok "Ventas insertadas. Evidencia: $LOG_DIR/seccion-IV-01-insercion-ventas.txt"
