// Registra los shards en mongos, habilita el sharding de farmabajio
// y crea la coleccion ventas con shard key { folio: "hashed" }.
// Ejecutar en el contenedor mongos. Es idempotente.

const admin = db.getSiblingDB("admin");
const config = db.getSiblingDB("config");

const listado = admin.runCommand({ listShards: 1 });
const existentes = (listado.shards || []).map((s) => s._id);

for (const [id, cadena] of [
  ["shard1rs", "shard1rs/shard1:27017"],
  ["shard2rs", "shard2rs/shard2:27017"]
]) {
  if (existentes.includes(id)) {
    print("Shard ya registrado: " + id);
  } else {
    print("Registrando " + cadena + "...");
    printjson(sh.addShard(cadena));
  }
}

sh.enableSharding("farmabajio");
print("Sharding habilitado para la base farmabajio.");

const meta = config.collections.findOne({ _id: "farmabajio.ventas" });
if (meta) {
  print("La coleccion farmabajio.ventas ya esta sharded con key:");
  printjson(meta.key);
} else {
  printjson(sh.shardCollection("farmabajio.ventas", { folio: "hashed" }));
}

print("\n--- sh.status() ---");
sh.status();
