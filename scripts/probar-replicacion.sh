#!/usr/bin/env bash
# Comprueba que las recetas insertadas en el primario son visibles en un secundario.
source "$(dirname "$0")/lib.sh"

ERRORES="$LOG_DIR/seccion-III-stderr.log"

log "Identificando dinamicamente un miembro SECONDARY..."
SECUNDARIO_HOST="$(dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 mongosh --quiet \
  --eval 'const s = rs.status(); const m = s.members.find(x => x.stateStr === "SECONDARY"); print(m ? m.name : "")' 2>/dev/null \
  | tr -d '\r' | tail -n 1)"
[[ -n "$SECUNDARIO_HOST" ]] || fail "No se encontro un secundario en rs.status()."
SECUNDARIO_SVC="$(servicio_desde_host "$SECUNDARIO_HOST")"
ok "Secundario elegido: $SECUNDARIO_HOST ($SECUNDARIO_SVC)"

# directConnection + readPreference=secondary obliga a leer del miembro elegido.
URI="mongodb://${SECUNDARIO_HOST}/?directConnection=true&readPreference=secondary"

log "Esperando que el secundario replique las 30 recetas..."
inicio=$SECONDS
while :; do
  total="$(dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 \
    mongosh --quiet "$URI" --eval 'print(db.getSiblingDB("farmabajio").recetas.countDocuments({}))' 2>/dev/null \
    | tr -d '\r' | tail -n 1)"
  [[ "$total" == "30" ]] && break
  if (( SECONDS - inicio >= 90 )); then
    fail "El secundario $SECUNDARIO_HOST no mostro 30 recetas en 90 s (ultimo conteo: ${total:-sin dato})."
  fi
  sleep 1
done
ok "El secundario $SECUNDARIO_HOST ya reporta 30 recetas."

log "Leyendo el documento testigo directamente del secundario..."
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 \
  mongosh --quiet "$URI" /scripts/leer-secundario.js 2>>"$ERRORES" \
  | tee "$LOG_DIR/seccion-III-02-replicacion-secundario.json"

log "Estado del replica set para contraste..."
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$(servicio_desde_host "$(obtener_primario_rs)")" \
  mongosh --quiet /scripts/estado-replica.js 2>>"$ERRORES" \
  | tee "$LOG_DIR/seccion-III-03-estado-tras-replicacion.json"
