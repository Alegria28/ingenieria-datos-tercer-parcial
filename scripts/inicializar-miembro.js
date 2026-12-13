// Inicializa un miembro de replica set usado por el cluster de sharding.
// Parametros por entorno:
//   RS_ID      nombre del replica set (cfgrs, shard1rs, shard2rs)
//   RS_MEMBER  host:puerto del unico miembro
//   CONFIG_SVR "1" si es un config server
// Es idempotente.

const id = process.env.RS_ID;
const miembro = process.env.RS_MEMBER;
const esConfig = process.env.CONFIG_SVR === "1";

if (!id || !miembro) {
  print("FALTAN VARIABLES RS_ID / RS_MEMBER");
  quit(1);
}

try {
  const estado = rs.status();
  if (estado.ok === 1) {
    print("Replica set " + id + " ya inicializado.");
    printjson(estado.members.map((m) => ({ name: m.name, stateStr: m.stateStr, health: m.health })));
    quit(0);
  }
} catch (e) {
  print("Replica set " + id + " sin inicializar (" + (e.codeName || e.code) + ").");
}

const configuracion = {
  _id: id,
  members: [{ _id: 0, host: miembro }]
};
if (esConfig) configuracion.configsvr = true;

printjson(rs.initiate(configuracion));
