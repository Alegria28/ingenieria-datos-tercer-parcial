SHELL := $(shell command -v bash 2>/dev/null || echo /bin/bash)
.DEFAULT_GOAL := help

# Proyecto: Ingenieria de Datos I - Tercer parcial
# Estudiante: Eduardo Arturo Alegria Vela

.PHONY: help up-standalone down-standalone clean-standalone \
        up-rs down-rs clean-rs seccion-ii seccion-iii seccion-iv \
        up-sharding down-sharding clean-sharding \
        evidencias reporte status down clean entorno

help:
	@echo "Laboratorio FarmaBajio - Eduardo Arturo Alegria Vela"
	@echo ""
	@echo "  make up-standalone    Levanta MongoDB standalone y crea farmabajio.recetas"
	@echo "  make seccion-ii       Ejecuta pruebas de modelado, validacion e indices"
	@echo "  make up-rs            Levanta e inicializa el replica set de 3 miembros"
	@echo "  make seccion-iii      Ejecuta pruebas de replicacion y failover"
	@echo "  make up-sharding      Levanta e inicializa el cluster de 2 shards"
	@echo "  make seccion-iv       Ejecuta pruebas de sharding y explain"
	@echo "  make evidencias       Ejecuta todo y guarda evidencias en evidencias/logs/"
	@echo "  make reporte          Genera reporte/reporte.pdf (pandoc + weasyprint)"
	@echo "  make status           Muestra los contenedores de los tres entornos"
	@echo "  make down             Detiene los servicios (conserva los datos)"
	@echo "  make clean            Elimina SOLO contenedores, redes y volumenes de este proyecto"
	@echo "  make entorno          Registra versiones y estado del entorno"
	@echo ""
	@echo "Puertos: standalone 27017 | replica set 27101-27103 | mongos 27200"

up-standalone:
	bash scripts/iniciar-standalone.sh

down-standalone:
	docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml down

clean-standalone:
	-@docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml down -v --remove-orphans
	-@docker volume rm -f fb-edu-standalone-datos

seccion-ii:
	bash scripts/pruebas-seccion-II.sh

up-rs:
	bash scripts/iniciar-replica.sh

down-rs:
	docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml down

clean-rs:
	-@docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml down -v --remove-orphans
	-@docker volume rm -f fb-edu-rs1-datos fb-edu-rs2-datos fb-edu-rs3-datos

seccion-iii:
	bash scripts/pruebas-seccion-III.sh

up-sharding:
	bash scripts/iniciar-sharding.sh

down-sharding:
	docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml down

clean-sharding:
	-@docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml down -v --remove-orphans
	-@docker volume rm -f fb-edu-cfg1-datos fb-edu-shard1-datos fb-edu-shard2-datos

seccion-iv:
	bash scripts/pruebas-seccion-IV.sh

evidencias:
	bash scripts/recolectar-evidencias.sh

entorno:
	bash scripts/capturar-entorno.sh

reporte:
	bash scripts/generar-reporte.sh

status:
	@echo "--- Standalone ---"
	@docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml ps || true
	@echo "--- Replica set ---"
	@docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml ps || true
	@echo "--- Sharding ---"
	@docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml ps || true

down:
	-@docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml down
	-@docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml down
	-@docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml down

clean:
	-@docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml down -v --remove-orphans
	-@docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml down -v --remove-orphans
	-@docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml down -v --remove-orphans
	-@docker volume rm -f fb-edu-standalone-datos fb-edu-rs1-datos fb-edu-rs2-datos fb-edu-rs3-datos fb-edu-cfg1-datos fb-edu-shard1-datos fb-edu-shard2-datos
	@echo "Recursos del proyecto eliminados. No se toco ningun otro recurso Docker."
