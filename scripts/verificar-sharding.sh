#!/usr/bin/env bash
# Verifica conteos, distribucion, balanceo y consultas con explain.
source "$(dirname "$0")/lib.sh"

CONTEO="$LOG_DIR/seccion-IV-02-conteo-distribucion.txt"
ERRORES="$LOG_DIR/seccion-IV-stderr.log"
: > "$ERRORES"

mongo_mongos() {
  dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos \
    mongosh --quiet "$@" 2>>"$ERRORES"
}

mongo_shard() {
  local servicio="$1"; shift
  dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T "$servicio" \
    mongosh --quiet "$@" 2>>"$ERRORES"
}

log "Verificando consistencia de conteos entre mongos y los shards..."
inicio=$SECONDS
while :; do
  TOTAL="$(mongo_mongos --eval 'print(db.getSiblingDB("farmabajio").ventas.countDocuments({}))' | tr -d '\r' | tail -n 1)"
  C1="$(mongo_shard shard1 --eval 'print(db.getSiblingDB("farmabajio").ventas.countDocuments({}))' | tr -d '\r' | tail -n 1)"
  C2="$(mongo_shard shard2 --eval 'print(db.getSiblingDB("farmabajio").ventas.countDocuments({}))' | tr -d '\r' | tail -n 1)"
  if [[ -n "$TOTAL" && -n "$C1" && -n "$C2" ]] && (( C1 + C2 == TOTAL )); then
    break
  fi
  if (( SECONDS - inicio >= 60 )); then
    warn "Los conteos aun no coinciden (mongos=$TOTAL, shard1=$C1, shard2=$C2). Se registran tal cual."
    break
  fi
  sleep 2
done
ok "Conteo mongos=$TOTAL; shard1=$C1; shard2=$C2; suma=$((C1 + C2))"

{
  echo "Fecha de ejecucion: $(date -Is)"
  echo "Estudiante: $ESTUDIANTE"
  echo
  echo "Documentos totales vistos por mongos: $TOTAL"
  echo "Documentos en shard1 (shard1rs): $C1"
  echo "Documentos en shard2 (shard2rs): $C2"
  echo "Suma de shards: $((C1 + C2))"
  if (( C1 + C2 == TOTAL )); then
    echo "Consistencia: OK (la suma coincide con el total)"
  else
    echo "Consistencia: REVISAR (la suma no coincide con el total)"
  fi
  echo
  echo "--- Distribucion reportada por mongos ---"
  mongo_mongos /scripts/distribucion-ventas.js
} | tee "$CONTEO"

log "Guardando estado del cluster y balanceador..."
mongo_mongos /scripts/estado-cluster.js | tee "$LOG_DIR/seccion-IV-03-estado-cluster.json"

log "Explain de busqueda por folio (shard key)..."
mongo_mongos /scripts/explain-folio.js | tee "$LOG_DIR/seccion-IV-04-explain-folio.json"

log "Explain de busqueda por sucursal (scatter-gather)..."
mongo_mongos /scripts/explain-sucursal.js | tee "$LOG_DIR/seccion-IV-05-explain-sucursal.json"

NSH_FOLIO="$(grep -o '"nShards": [0-9]*' "$LOG_DIR/seccion-IV-04-explain-folio.json" | head -1 | grep -o '[0-9]*' || true)"
NSH_SUC="$(grep -o '"nShards": [0-9]*' "$LOG_DIR/seccion-IV-05-explain-sucursal.json" | head -1 | grep -o '[0-9]*' || true)"
{
  echo "Resumen de consultas:"
  echo "  Consulta por folio  -> shards involucrados: ${NSH_FOLIO:-sin dato}"
  echo "  Consulta por sucursal -> shards involucrados: ${NSH_SUC:-sin dato}"
} | tee -a "$CONTEO"

ok "Seccion IV verificada. Evidencias en $LOG_DIR/seccion-IV-*"
