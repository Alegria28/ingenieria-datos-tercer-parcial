#!/usr/bin/env bash
# Ejecuta todas las pruebas y deja las evidencias en evidencias/logs/.
# No borra volumenes: para limpiar usa "make clean".
source "$(dirname "$0")/lib.sh"

log "=============================================================="
log " Recoleccion completa de evidencias - $ESTUDIANTE"
log "=============================================================="

"$ROOT_DIR/scripts/capturar-entorno.sh"
"$ROOT_DIR/scripts/pruebas-seccion-II.sh"
"$ROOT_DIR/scripts/pruebas-seccion-III.sh"
"$ROOT_DIR/scripts/pruebas-seccion-IV.sh"

log "=============================================================="
ok "Evidencias generadas en $LOG_DIR"
log "Servicios aun activos. Detenlos con: make down"
log "=============================================================="
