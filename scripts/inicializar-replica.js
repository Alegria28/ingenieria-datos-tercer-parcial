// Inicializa el replica set rs0 con tres miembros.
// Ejecutar una sola vez en mongo1. Es idempotente.

try {
  const estado = rs.status();
  if (estado.ok === 1) {
    print("El replica set ya estaba inicializado. No se modifica.");
    printjson(estado.members.map((m) => ({ name: m.name, stateStr: m.stateStr, health: m.health })));
    quit(0);
  }
} catch (e) {
  print("Replica set sin inicializar (" + (e.codeName || e.code) + "). Se procede a iniciar.");
}

const configuracion = {
  _id: "rs0",
  members: [
    { _id: 0, host: "rs1:27017", priority: 1 },
    { _id: 1, host: "rs2:27017", priority: 1 },
    { _id: 2, host: "rs3:27017", priority: 1 }
  ]
};

printjson(rs.initiate(configuracion));
