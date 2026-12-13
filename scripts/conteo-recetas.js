// Muestra el conteo y un documento de ejemplo de farmabajio.recetas.

const d = db.getSiblingDB("farmabajio");
print("Base de datos: " + d.getName());
print("Colecciones: " + d.getCollectionNames().sort().join(", "));
print("Total de recetas: " + d.recetas.countDocuments({}));
print("Pacientes distintos: " + d.recetas.distinct("paciente.curp").length);
print("Sucursales: " + d.recetas.distinct("sucursal").sort().join(", "));
print("\nDocumento de ejemplo:");
printjson(d.recetas.findOne({}, { _id: 0 }));
print("\nOpciones de la coleccion:");
printjson(d.getCollectionInfos({ name: "recetas" })[0].options);
