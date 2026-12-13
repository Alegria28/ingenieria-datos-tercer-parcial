// Crea el indice que acelera la busqueda de recetas por paciente.

const d = db.getSiblingDB("farmabajio");
const resultado = d.recetas.createIndex(
  { "paciente.curp": 1 },
  { name: "paciente_curp_1" }
);
print("Resultado de createIndex: " + resultado);
print("Indices actuales:");
printjson(d.recetas.getIndexes());
