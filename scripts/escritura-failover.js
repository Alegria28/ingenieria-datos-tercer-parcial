// Verifica que el nuevo primario acepta escrituras.
// Se ejecuta sobre el primario recien elegido.

const hello = db.adminCommand({ hello: 1 });
if (!hello.isWritablePrimary) {
  print("FALLO: el miembro consultado no es primario (" + hello.me + ").");
  quit(1);
}

const d = db.getSiblingDB("farmabajio");
d.recetas.insertOne({
  folio: "REC-EDU-FO-" + Date.now(),
  paciente: {
    nombre: "Paciente Failover",
    curp: "FBAJFO0001HAGU0001",
    fechaNacimiento: new Date("1992-03-10")
  },
  medico: { nombre: "Dr. Failover", cedula: "9999999", especialidad: "General" },
  fecha: new Date(),
  sucursal: "Jalisco",
  medicamentos: [
    { nombre: "Ibuprofeno 400 mg", dosis: "1 tableta cada 8 h", cantidad: NumberInt(1) }
  ],
  diagnostico: "Prueba de escritura tras failover"
});

print("ESCRITURA_OK en " + hello.me);
print("Total de recetas ahora: " + d.recetas.countDocuments({}));
