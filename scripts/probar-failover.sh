#!/usr/bin/env bash
# Provoca la caida del primario, mide la deteccion del nuevo primario y
# comprueba el estado del nodo cuando se reinicia.
source "$(dirname "$0")/lib.sh"

EVIDENCIA="$LOG_DIR/seccion-III-04-failover.txt"
: > "$EVIDENCIA"

registrar() { echo "$*" | tee -a "$EVIDENCIA"; }

PRIMARIO_HOST="$(obtener_primario_rs)"
[[ -n "$PRIMARIO_HOST" ]] || fail "No hay primario antes de la prueba."
PRIMARIO_SVC="$(servicio_desde_host "$PRIMARIO_HOST")"
[[ -n "$PRIMARIO_SVC" ]] || fail "No se pudo mapear $PRIMARIO_HOST."

if [[ "$PRIMARIO_SVC" == "mongo1" ]]; then OBSERVADOR="mongo2"; else OBSERVADOR="mongo1"; fi
NUM="${PRIMARIO_SVC#mongo}"
CONTENEDOR="${PREFIJO}-rs${NUM}"

leer_primario() {
  dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$OBSERVADOR" mongosh --quiet \
    --eval 'const h = db.adminCommand({hello: 1}); print(h.primary || "")' 2>/dev/null \
    | tr -d '\r' | tail -n 1
}

registrar "Fecha: $(date -Is)"
registrar "Primario antes de la prueba: $PRIMARIO_HOST ($PRIMARIO_SVC / $CONTENEDOR)"
registrar "Observador: $OBSERVADOR"
registrar ""
registrar "--- Deteniendo el contenedor del primario con docker compose stop ---"
dc "$PROYECTO_RS" "$COMPOSE_RS" stop "$PRIMARIO_SVC" | tee -a "$EVIDENCIA"

inicio_ms="$(date +%s%3N)"
NUEVO_HOST=""
while :; do
  NUEVO_HOST="$(leer_primario)"
  if [[ -n "$NUEVO_HOST" && "$NUEVO_HOST" != "$PRIMARIO_HOST" ]]; then
    break
  fi
  if (( $(date +%s%3N) - inicio_ms > 90000 )); then
    fail "No se detecto un nuevo primario en 90 s. Revisa los logs del replica set."
  fi
  sleep 0.25
done
fin_ms="$(date +%s%3N)"
DURACION_MS=$(( fin_ms - inicio_ms ))

NUEVO_SVC="$(servicio_desde_host "$NUEVO_HOST")"
registrar ""
registrar "Nuevo primario: $NUEVO_HOST ($NUEVO_SVC)"
registrar "Tiempo desde 'docker compose stop' hasta detectar el nuevo primario: ${DURACION_MS} ms"

registrar ""
registrar "--- Estado del replica set despues de la eleccion ---"
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$OBSERVADOR" \
  mongosh --quiet /scripts/estado-replica.js | tee -a "$EVIDENCIA"

registrar ""
registrar "--- Prueba de escritura en el nuevo primario ---"
if dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$NUEVO_SVC" \
  mongosh --quiet /scripts/escritura-failover.js | tee -a "$EVIDENCIA"; then
  registrar "Disponibilidad de escritura: OK"
else
  registrar "Disponibilidad de escritura: FALLO"
  fail "El nuevo primario no acepto escrituras."
fi

registrar ""
registrar "--- Reiniciando el primario anterior ($PRIMARIO_SVC) ---"
dc "$PROYECTO_RS" "$COMPOSE_RS" start "$PRIMARIO_SVC" | tee -a "$EVIDENCIA"
esperar_contenedor "$CONTENEDOR" 120

registrar "Esperando a que $PRIMARIO_HOST se reincorpore al replica set..."
inicio=$SECONDS
ESTADO_MIEMBRO=""
while :; do
  ESTADO_MIEMBRO="$(dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$OBSERVADOR" mongosh --quiet \
    --eval "const s = rs.status(); const m = s.members.find(x => x.name.startsWith('rs${NUM}')); print(m ? m.stateStr : 'AUSENTE')" 2>/dev/null \
    | tr -d '\r' | tail -n 1)"
  [[ "$ESTADO_MIEMBRO" == "PRIMARY" || "$ESTADO_MIEMBRO" == "SECONDARY" ]] && break
  if (( SECONDS - inicio >= 180 )); then
    fail "El primario anterior no se reincorporo en 180 s (ultimo estado: ${ESTADO_MIEMBRO:-sin dato})."
  fi
  sleep 1
done

registrar "Estado del primario anterior tras reincorporarse: $ESTADO_MIEMBRO"
registrar ""
registrar "--- Estado final del replica set ---"
dc "$PROYECTO_RS" "$COMPOSE_RS" exec -T "$OBSERVADOR" \
  mongosh --quiet /scripts/estado-replica.js | tee -a "$EVIDENCIA"

registrar ""
registrar "--- Contenedores ---"
dc "$PROYECTO_RS" "$COMPOSE_RS" ps | tee -a "$EVIDENCIA"

ok "Prueba de failover completada en ${DURACION_MS} ms. Evidencia: $EVIDENCIA"
