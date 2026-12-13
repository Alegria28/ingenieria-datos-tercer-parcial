// Explain de una busqueda por folio (shard key hashed).
// Debe ser una consulta dirigida a un solo shard.

load("/scripts/explain-comun.js");

const d = db.getSiblingDB("farmabajio");
let folio = "FBAJ-EDU-000001";
if (d.ventas.countDocuments({ folio }) === 0) {
  const primero = d.ventas.findOne({}, { folio: 1 });
  if (!primero) { print("No hay ventas para analizar."); quit(1); }
  folio = primero.folio;
}

const explicacion = d.ventas.find({ folio: folio }).explain("executionStats");
print(JSON.stringify(globalThis.resumirExplain(explicacion, { folio: folio }), null, 2));
