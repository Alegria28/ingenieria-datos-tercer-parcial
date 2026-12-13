#!/usr/bin/env bash
# Levanta los tres miembros e inicializa el replica set rs0.
source "$(dirname "$0")/lib.sh"

log "Levantando replica set (proyecto $PROYECTO_RS)..."
dc "$PROYECTO_RS" "$COMPOSE_RS" up -d
esperar_contenedor "${PREFIJO}-rs1" 90
esperar_contenedor "${PREFIJO}-rs2" 90
esperar_contenedor "${PREFIJO}-rs3" 90

log "Inicializando replica set rs0..."
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 \
  mongosh --quiet /scripts/inicializar-replica.js

log "Esperando eleccion del primario..."
inicio=$SECONDS
while :; do
  primario="$(obtener_primario_rs)"
  [[ -n "$primario" ]] && break
  if (( SECONDS - inicio >= 90 )); then
    fail "No se detecto un primario en 90 s. Revisa: docker compose -p $PROYECTO_RS logs"
  fi
  sleep 1
done
ok "Primario elegido: $primario"

dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T mongo1 \
  mongosh --quiet /scripts/estado-replica.js
