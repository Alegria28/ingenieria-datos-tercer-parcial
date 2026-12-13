# Comandos ejecutados

Registro de los comandos utilizados para producir las evidencias. Todos se ejecutaron desde la raíz del repositorio, en Linux, con Docker y Docker Compose disponibles.

## Entorno

```bash
docker --version
docker compose version
docker image inspect mongo:7.0.14 --format '{{.RepoTags}} {{.Id}}'
make entorno
```

## Sección II — modelado, validación e índices

```bash
make up-standalone

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/conteo-recetas.js

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/validacion-recetas.js

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/eliminar-indice.js

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/consulta-explain.js

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/crear-indice.js

docker compose -p farmabajio-eduardo-standalone \
  -f infraestructura/standalone/compose.yaml \
  exec -T mongo mongosh --quiet /scripts/consulta-explain.js
```

## Sección III — replica set

```bash
make up-rs

docker compose -p farmabajio-eduardo-replica-set \
  -f infraestructura/replica-set/compose.yaml \
  exec -T mongo1 mongosh --quiet /scripts/estado-replica.js

make seccion-iii
# Equivalente a:
#   scripts/iniciar-replica.sh
#   scripts/seed-replica.sh
#   scripts/probar-replicacion.sh
#   scripts/probar-failover.sh
```

La prueba de failover ejecuta internamente:

```bash
docker compose -p farmabajio-eduardo-replica-set \
  -f infraestructura/replica-set/compose.yaml stop mongo1
# ...sondeo de hello.primary cada 250 ms...
docker compose -p farmabajio-eduardo-replica-set \
  -f infraestructura/replica-set/compose.yaml start mongo1
```

## Sección IV — sharding

```bash
make up-sharding

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T mongos mongosh --quiet /scripts/estado-cluster.js

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T mongos mongosh --quiet /scripts/gen-ventas.js

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T shard1 mongosh --quiet \
  --eval 'print(db.getSiblingDB("farmabajio").ventas.countDocuments({}))'

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T shard2 mongosh --quiet \
  --eval 'print(db.getSiblingDB("farmabajio").ventas.countDocuments({}))'

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T mongos mongosh --quiet /scripts/explain-folio.js

docker compose -p farmabajio-eduardo-sharding \
  -f infraestructura/sharding/compose.yaml \
  exec -T mongos mongosh --quiet /scripts/explain-sucursal.js
```

## Cierre y limpieza

```bash
make down    # detiene los servicios y conserva los volumenes
make clean   # elimina SOLO los recursos de este proyecto
```

## Generación del PDF

```bash
make reporte
# o directamente:
bash scripts/generar-reporte.sh
```
