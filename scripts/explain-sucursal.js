// Explain de una busqueda por sucursal (campo que NO es shard key).
// Debe requerir scatter-gather sobre todos los shards.

load("/scripts/explain-comun.js");

const d = db.getSiblingDB("farmabajio");
const sucursal = "Aguascalientes";
const explicacion = d.ventas.find({ sucursal: sucursal }).explain("executionStats");
print(JSON.stringify(globalThis.resumirExplain(explicacion, { sucursal: sucursal }), null, 2));
