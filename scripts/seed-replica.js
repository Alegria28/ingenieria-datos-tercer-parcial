// Inserta recetas de prueba en el primario del replica set.
// Se ejecuta sobre el miembro que el script de shell identifica como primario.

load("/scripts/esquema-recetas.js");

const d = db.getSiblingDB("farmabajio");
d.recetas.drop();
d.createCollection("recetas", {
  validator: { $jsonSchema: globalThis.validadorRecetas },
  validationLevel: "strict",
  validationAction: "error"
});

function pad(n, ancho) { return String(n).padStart(ancho, "0"); }

const sucursales = ["Aguascalientes", "Zacatecas", "Jalisco"];
const documentos = [];
for (let i = 1; i <= 30; i++) {
  documentos.push({
    folio: "REC-EDU-RS-" + pad(i, 4),
    paciente: {
      nombre: "Paciente Replica " + pad(i, 2),
      curp: "FBAJRS" + pad(i, 4) + "HAGU" + pad(i, 4),
      fechaNacimiento: new Date("1985-05-15")
    },
    medico: {
      nombre: "Dra. Replica",
      cedula: "7654321",
      especialidad: "Medicina General"
    },
    fecha: new Date("2026-11-20T10:00:00Z"),
    sucursal: sucursales[(i - 1) % 3],
    medicamentos: [
      { nombre: "Paracetamol 500 mg", dosis: "1 tableta cada 8 h", cantidad: NumberInt(1) }
    ],
    diagnostico: "Prueba de replicacion"
  });
}

d.recetas.insertMany(documentos, { ordered: true });
const hello = db.adminCommand({ hello: 1 });
print("Insertadas " + d.recetas.countDocuments({}) + " recetas en el primario " + hello.primary);
print("Folio testigo: REC-EDU-RS-0001");
