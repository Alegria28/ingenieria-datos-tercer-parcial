// Muestra la configuracion del cluster: shards, bases, coleccion sharded y balanceador.

const admin = db.getSiblingDB("admin");
const config = db.getSiblingDB("config");

const shards = admin.runCommand({ listShards: 1 });
const coleccion = config.collections.findOne({ _id: "farmabajio.ventas" });
const balanceador = admin.runCommand({ balancerStatus: 1 });

const salida = {
  shards: (shards.shards || []).map((s) => ({
    id: s._id,
    host: s.host,
    estado: s.state,
    replica_set: s.replicaSet || null
  })),
  bases_de_datos: admin.runCommand({ listDatabases: 1 }).databases.map((b) => b.name),
  coleccion_ventas: coleccion ? {
    shard_key: coleccion.key,
    unico: Boolean(coleccion.unique),
    no_balancear: Boolean(coleccion.noBalance)
  } : null,
  balanceador: {
    modo: balanceador.mode,
    en_ronda: Boolean(balanceador.inBalancerRound),
    rondas: balanceador.numBalancerRounds
  }
};

print(JSON.stringify(salida, null, 2));
