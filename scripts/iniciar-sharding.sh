#!/usr/bin/env bash
# Levanta config server + dos shards, inicializa los replica sets,
# arranca mongos y registra los shards.
source "$(dirname "$0")/lib.sh"

log "Levantando config server y shards (proyecto $PROYECTO_SHARD)..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" up -d cfg1 shard1 shard2
esperar_contenedor "${PREFIJO}-cfg1" 90
esperar_contenedor "${PREFIJO}-shard1" 90
esperar_contenedor "${PREFIJO}-shard2" 90

log "Inicializando replica set del config server (cfgrs)..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T -e RS_ID=cfgrs -e RS_MEMBER=cfg1:27017 -e CONFIG_SVR=1 cfg1 \
  mongosh --quiet /scripts/inicializar-miembro.js
esperar_js "$PROYECTO_SHARD" "$COMPOSE_SHARD" cfg1 \
  'const h = db.adminCommand({hello: 1}); quit(h.isWritablePrimary ? 0 : 1)' \
  "Config server primario disponible" 90

log "Inicializando replica set shard1rs..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T -e RS_ID=shard1rs -e RS_MEMBER=shard1:27017 -e CONFIG_SVR=0 shard1 \
  mongosh --quiet /scripts/inicializar-miembro.js
esperar_js "$PROYECTO_SHARD" "$COMPOSE_SHARD" shard1 \
  'const h = db.adminCommand({hello: 1}); quit(h.isWritablePrimary ? 0 : 1)' \
  "Shard 1 primario disponible" 90

log "Inicializando replica set shard2rs..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T -e RS_ID=shard2rs -e RS_MEMBER=shard2:27017 -e CONFIG_SVR=0 shard2 \
  mongosh --quiet /scripts/inicializar-miembro.js
esperar_js "$PROYECTO_SHARD" "$COMPOSE_SHARD" shard2 \
  'const h = db.adminCommand({hello: 1}); quit(h.isWritablePrimary ? 0 : 1)' \
  "Shard 2 primario disponible" 90

log "Arrancando mongos..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" up -d mongos
esperar_js "$PROYECTO_SHARD" "$COMPOSE_SHARD" mongos \
  'quit(db.adminCommand({ping: 1}).ok ? 0 : 1)' \
  "Router mongos disponible" 120
esperar_contenedor "${PREFIJO}-mongos" 120

log "Registrando shards y habilitando farmabajio.ventas..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos \
  mongosh --quiet /scripts/inicializar-mongos.js

log "Verificando que el cluster reconoce los dos shards..."
dc "$PROYECTO_SHARD" "$COMPOSE_SHARD" exec -T mongos \
  mongosh --quiet /scripts/estado-cluster.js

ok "Cluster de sharding listo. mongos en 127.0.0.1:27200"
