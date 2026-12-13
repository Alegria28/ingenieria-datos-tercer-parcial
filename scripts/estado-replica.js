// Muestra el estado completo del replica set y quien es el primario actual.

const estado = rs.status();
const hello = db.adminCommand({ hello: 1 });

const salida = {
  ok: estado.ok,
  conjunto: estado.set,
  mi_host: hello.me,
  primario_actual: hello.primary || null,
  es_primario: Boolean(hello.isWritablePrimary),
  miembros: estado.members.map((m) => ({
    nombre: m.name,
    estado: m.stateStr,
    salud: m.health,
    uptime_segundos: m.uptime
  }))
};

print(JSON.stringify(salida, null, 2));
