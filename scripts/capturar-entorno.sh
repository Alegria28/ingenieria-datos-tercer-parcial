#!/usr/bin/env bash
# Registra versiones y datos del entorno usados en las evidencias.
source "$(dirname "$0")/lib.sh"

SALIDA="$LOG_DIR/seccion-0-entorno.txt"
{
  echo "Fecha de ejecucion: $(date -Is)"
  echo "Estudiante: $ESTUDIANTE"
  echo "Directorio del proyecto: $ROOT_DIR"
  echo
  echo "--- Sistema operativo ---"
  uname -a
  echo
  echo "--- Docker ---"
  docker version
  echo
  echo "--- Docker Compose ---"
  docker compose version
  echo
  echo "--- Git ---"
  git --version
  echo
  echo "--- GitHub CLI ---"
  gh --version 2>/dev/null | head -3 || echo "gh no disponible"
  echo
  echo "--- Imagen MongoDB fijada ---"
  docker image inspect mongo:7.0.14 --format 'RepoTags={{.RepoTags}} Id={{.Id}} Created={{.Created}}'
  echo
  echo "--- Contenedores de este proyecto ---"
  docker ps -a --filter "name=${PREFIJO}-" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
  echo
  echo "--- Redes de este proyecto ---"
  docker network ls --filter "name=${PREFIJO}-" --format 'table {{.Name}}\t{{.Driver}}'
  echo
  echo "--- Volumenes de este proyecto ---"
  docker volume ls --filter "name=${PREFIJO}-" --format 'table {{.Name}}\t{{.Driver}}'
} | tee "$SALIDA"

ok "Entorno registrado en $SALIDA"
