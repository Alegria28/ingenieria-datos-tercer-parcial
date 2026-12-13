// Comprueba que el validador rechaza recetas sin paciente y sin medicamentos.
// Sale con codigo 0 solo si AMBOS documentos son rechazados con codigo 121.

const d = db.getSiblingDB("farmabajio");

function recetaBase() {
  return {
    folio: "REC-EDU-INVALIDA-" + Date.now(),
    paciente: {
      nombre: "Paciente de Prueba",
      curp: "FBAJ999999HAGU9999",
      fechaNacimiento: new Date("1990-01-01")
    },
    medico: { nombre: "Dr. Prueba", cedula: "0000000", especialidad: "General" },
    fecha: new Date(),
    sucursal: "Aguascalientes",
    medicamentos: [
      { nombre: "Paracetamol 500 mg", dosis: "1 tableta cada 8 h", cantidad: NumberInt(1) }
    ]
  };
}

let fallos = 0;

function intentarRechazo(caso, documento) {
  try {
    d.recetas.insertOne(documento);
    print("FALLO [" + caso + "]: MongoDB acepto el documento, pero debio rechazarlo.");
    fallos++;
    // Limpieza defensiva para no contaminar el conteo.
    d.recetas.deleteOne({ folio: documento.folio });
  } catch (e) {
    const ok = e.code === 121;
    print("CASO: " + caso);
    print("  rechazado: " + ok);
    print("  codigo: " + e.code + " (" + (e.codeName || "sin codeName") + ")");
    print("  mensaje: " + e.message);
    if (!ok) fallos++;
  }
}

const sinPaciente = recetaBase();
delete sinPaciente.paciente;
intentarRechazo("receta sin paciente", sinPaciente);

const sinMedicamentos = recetaBase();
delete sinMedicamentos.medicamentos;
intentarRechazo("receta sin medicamentos", sinMedicamentos);

const conArregloVacio = recetaBase();
conArregloVacio.medicamentos = [];
intentarRechazo("receta con arreglo de medicamentos vacio", conArregloVacio);

print("Documentos en recetas despues de las pruebas: " + d.recetas.countDocuments({}));
if (fallos > 0) {
  print("RESULTADO: FALLO. Algun caso no fue rechazado como se esperaba.");
  quit(1);
}
print("RESULTADO: OK. Todos los documentos invalidos fueron rechazados con codigo 121.");
quit(0);
