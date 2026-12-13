// Distribucion real de documentos y chunks de farmabajio.ventas.
// La salida de texto la produce mongos; el conteo por shard se obtiene
// en el script de shell consultando cada shard directamente.

const d = db.getSiblingDB("farmabajio");
const config = db.getSiblingDB("config");
const meta = config.collections.findOne({ _id: "farmabajio.ventas" });

print("Total de ventas visibles por mongos: " + d.ventas.countDocuments({}));
print("");
print("--- getShardDistribution() ---");
print(d.ventas.getShardDistribution());

print("--- Chunks por shard (config.chunks) ---");
if (!meta) {
  print("No se encontro metadata de farmabajio.ventas en config.collections.");
} else {
  // En MongoDB 7.0 los chunks se relacionan con la coleccion por uuid, no por ns.
  const chunks = config.chunks.aggregate([
    { $match: { uuid: meta.uuid } },
    { $group: { _id: "$shard", chunks: { $sum: 1 } } },
    { $sort: { _id: 1 } }
  ]).toArray();
  printjson(chunks);
}
