// Crea la base farmabajio y la coleccion recetas con validacion $jsonSchema.
// Es idempotente: si la coleccion existe, actualiza el validador.
// Ejecutar en el contenedor standalone.

load("/scripts/esquema-recetas.js");

const d = db.getSiblingDB("farmabajio");
const existe = d.getCollectionNames().includes("recetas");

const opciones = {
  validator: { $jsonSchema: globalThis.validadorRecetas },
  validationLevel: "strict",
  validationAction: "error"
};

if (!existe) {
  d.createCollection("recetas", opciones);
  print("Coleccion farmabajio.recetas creada con validador $jsonSchema.");
} else {
  d.runCommand({ collMod: "recetas", ...opciones });
  print("Validador actualizado en farmabajio.recetas.");
}

print("Documentos actuales en recetas: " + d.recetas.countDocuments({}));
printjson(d.getCollectionInfos({ name: "recetas" })[0].options);
