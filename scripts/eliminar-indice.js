// Elimina el indice de paciente.curp para dejar el escenario "antes".
// Tambien muestra los indices existentes.

const d = db.getSiblingDB("farmabajio");
const indices = d.recetas.getIndexes();
if (indices.some((i) => i.name === "paciente_curp_1")) {
  d.recetas.dropIndex("paciente_curp_1");
  print("Indice paciente_curp_1 eliminado.");
} else {
  print("El indice paciente_curp_1 no existia.");
}
print("Indices actuales:");
printjson(d.recetas.getIndexes());
