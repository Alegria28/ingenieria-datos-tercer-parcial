#!/usr/bin/env bash
# Ejecuta y registra las pruebas de la Seccion II.
source "$(dirname "$0")/lib.sh"

ERRORES="$LOG_DIR/seccion-II-stderr.log"
: > "$ERRORES"

mongo() {
  dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" exec -T mongo \
    mongosh --quiet "$@" 2>>"$ERRORES"
}

log "=== Seccion II: modelo, validacion e indices ==="

"$ROOT_DIR/scripts/iniciar-standalone.sh"

{
  echo "Fecha de ejecucion: $(date -Is)"
  echo "Estudiante: $ESTUDIANTE"
  echo
  echo "--- docker compose ps ---"
  dc "$PROYECTO_STANDALONE" "$COMPOSE_STANDALONE" ps
} | tee "$LOG_DIR/seccion-II-00-estado-servicio.txt"

log "Capturando documento de ejemplo y conteo inicial..."
mongo /scripts/conteo-recetas.js | tee "$LOG_DIR/seccion-II-01-documento-y-conteo.txt"

log "Comprobando rechazo de recetas invalidas..."
if ! mongo /scripts/validacion-recetas.js | tee "$LOG_DIR/seccion-II-02-validacion.txt"; then
  fail "La validacion no rechazo todos los documentos invalidos. Revisa $LOG_DIR/seccion-II-02-validacion.txt"
fi

log "Dejando la coleccion sin el indice de paciente para medir el escenario ANTES..."
mongo /scripts/eliminar-indice.js | tee "$LOG_DIR/seccion-II-03-eliminar-indice.txt"

log "Midiendo la consulta ANTES de crear el indice..."
mongo /scripts/consulta-explain.js | tee "$LOG_DIR/seccion-II-04-explain-antes.json"

if ! grep -q '"usa_collscan": true' "$LOG_DIR/seccion-II-04-explain-antes.json"; then
  fail "Se esperaba COLLSCAN antes del indice. Revisa seccion-II-04-explain-antes.json"
fi

log "Creando indice { paciente.curp: 1 }..."
mongo /scripts/crear-indice.js | tee "$LOG_DIR/seccion-II-05-crear-indice.txt"

log "Midiendo la MISMA consulta DESPUES del indice..."
mongo /scripts/consulta-explain.js | tee "$LOG_DIR/seccion-II-06-explain-despues.json"

if ! grep -q '"usa_ixscan": true' "$LOG_DIR/seccion-II-06-explain-despues.json"; then
  fail "Se esperaba IXSCAN despues del indice. Revisa seccion-II-06-explain-despues.json"
fi

log "Conteo final..."
mongo /scripts/conteo-recetas.js | tee "$LOG_DIR/seccion-II-07-conteo-final.txt"

ok "Seccion II completada. Evidencias en $LOG_DIR/seccion-II-*.txt|json"
