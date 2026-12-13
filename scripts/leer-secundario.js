// Lectura de comprobacion directamente en un secundario.
// Se ejecuta con directConnection=true y readPreference=secondary contra
// el host de un miembro que rs.status() reporta como SECONDARY.

const hello = db.adminCommand({ hello: 1 });
if (hello.isWritablePrimary) {
  print("ERROR: el miembro consultado es primario; la prueba exige un secundario.");
  quit(1);
}

const d = db.getSiblingDB("farmabajio");
const testigo = d.recetas.findOne({ folio: "REC-EDU-RS-0001" }, { _id: 0, folio: 1, paciente: 1 });

const salida = {
  servidor_que_respondio: hello.me,
  primario_del_conjunto: hello.primary || null,
  es_primario: Boolean(hello.isWritablePrimary),
  total_recetas_visibles: d.recetas.countDocuments({}),
  folio_testigo_encontrado: Boolean(testigo),
  testigo: testigo
};

print(JSON.stringify(salida, null, 2));
