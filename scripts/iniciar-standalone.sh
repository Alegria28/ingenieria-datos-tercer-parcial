#!/usr/bin/env bash
# Levanta MongoDB standalone y prepara farmabajio.recetas.
source "$(dirname "$0")/lib.sh"

log "Levantando MongoDB standalone (proyecto $PROYECTO_STANDALONE)..."
dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" up -d
esperar_contenedor "${PREFIJO}-standalone" 90

log "Creando base farmabajio y coleccion recetas con validador..."
dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" exec -T mongo \
  mongosh --quiet /scripts/inicializar-standalone.js

TOTAL="$(dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" exec -T mongo \
  mongosh --quiet --eval 'print(db.getSiblingDB("farmabajio").recetas.countDocuments({}))' \
  | tr -d '\r' | tail -n 1)"
if [[ "${TOTAL:-0}" -lt 10000 ]]; then
  log "Generando 10,000 recetas de prueba (conteo actual: ${TOTAL:-0})..."
  dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" exec -T mongo \
    mongosh --quiet /scripts/gen-recetas.js
else
  ok "La coleccion ya contiene $TOTAL recetas; no se regeneran."
fi

ok "Standalone listo en 127.0.0.1:27017"
