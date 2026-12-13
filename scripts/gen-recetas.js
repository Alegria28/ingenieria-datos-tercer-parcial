// Genera 10,000 recetas sinteticas y reproducibles (semilla fija).
// No usa datos personales reales: nombres, CURP y telefonos son ficticios.
// Ejecutar en el contenedor standalone: mongosh --quiet /scripts/gen-recetas.js

const SEMILLA = 202612061; // semilla exclusiva de Eduardo
const TOTAL = 10000;
const PACIENTES = 2000;     // 5 recetas por paciente
const LOTE = 1000;

function mulberry32(a) {
  return function () {
    a |= 0;
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const rnd = mulberry32(SEMILLA);
const elegir = (arr) => arr[Math.floor(rnd() * arr.length)];
const entero = (min, max) => min + Math.floor(rnd() * (max - min + 1));
const pad = (n, ancho) => String(n).padStart(ancho, "0");

const nombres = ["Ana", "Luis", "Maria", "Jorge", "Sofia", "Carlos", "Elena", "Miguel",
  "Lucia", "Diego", "Fernanda", "Ricardo", "Paola", "Alberto", "Daniela", "Hector",
  "Valeria", "Raul", "Camila", "Arturo"];
const apellidos = ["Garcia", "Lopez", "Martinez", "Hernandez", "Perez", "Gonzalez",
  "Rodriguez", "Sanchez", "Ramirez", "Torres", "Vazquez", "Flores", "Aguilar",
  "Mendoza", "Cruz", "Ortiz"];
const medicos = [
  { nombre: "Dra. Laura Medina", cedula: "1234567", especialidad: "Medicina General" },
  { nombre: "Dr. Sergio Alvarez", cedula: "2345678", especialidad: "Pediatria" },
  { nombre: "Dra. Patricia Nunez", cedula: "3456789", especialidad: "Cardiologia" },
  { nombre: "Dr. Mario Cervantes", cedula: "4567890", especialidad: "Dermatologia" },
  { nombre: "Dra. Rosa Ibarra", cedula: "5678901", especialidad: "Medicina Interna" }
];
const medicamentos = [
  { nombre: "Paracetamol 500 mg", dosis: "1 tableta cada 8 h" },
  { nombre: "Amoxicilina 500 mg", dosis: "1 capsula cada 12 h" },
  { nombre: "Ibuprofeno 400 mg", dosis: "1 tableta cada 8 h" },
  { nombre: "Omeprazol 20 mg", dosis: "1 capsula en ayunas" },
  { nombre: "Loratadina 10 mg", dosis: "1 tableta cada 24 h" },
  { nombre: "Metformina 850 mg", dosis: "1 tableta con alimentos" },
  { nombre: "Salbutamol 100 mcg", dosis: "2 inhalaciones cada 6 h" },
  { nombre: "Losartan 50 mg", dosis: "1 tableta cada 24 h" }
];
const diagnosticos = ["Infeccion respiratoria", "Dolor agudo", "Gastritis",
  "Alergia estacional", "Diabetes controlada", "Hipertension", "Dermatitis"];
const sucursales = ["Aguascalientes", "Zacatecas", "Jalisco"];

const d = db.getSiblingDB("farmabajio");
d.recetas.deleteMany({});
print("Contenido previo eliminado. Generando " + TOTAL + " recetas con semilla " + SEMILLA + "...");

let insertados = 0;
for (let inicio = 0; inicio < TOTAL; inicio += LOTE) {
  const documentos = [];
  const fin = Math.min(inicio + LOTE, TOTAL);
  for (let i = inicio; i < fin; i++) {
    const idPaciente = i % PACIENTES;
    const base = new Date(Date.UTC(1950, 0, 1));
    const fechaNacimiento = new Date(base.getTime() + entero(0, 20000) * 86400000);
    const fechaReceta = new Date(Date.UTC(2025, 0, 1) + entero(0, 690) * 86400000);
    const numMedicamentos = entero(1, 3);
    const meds = [];
    for (let m = 0; m < numMedicamentos; m++) {
      const med = elegir(medicamentos);
      meds.push({
        nombre: med.nombre,
        dosis: med.dosis,
        cantidad: NumberInt(entero(1, 3)),
        instrucciones: elegir(["Tomar con agua", "No exceder la dosis", "Completar el tratamiento"])
      });
    }
    const nombrePaciente = elegir(nombres) + " " + elegir(apellidos) + " " + elegir(apellidos);
    documentos.push({
      folio: "REC-EDU-" + pad(i + 1, 6),
      paciente: {
        nombre: nombrePaciente,
        // Identificador sintetico de 18 caracteres; no corresponde a una CURP real.
        curp: "FBAJ" + pad(idPaciente, 6) + "HAGU" + pad(idPaciente % 10000, 4),
        fechaNacimiento: fechaNacimiento,
        telefono: "449" + pad(entero(0, 9999999), 7)
      },
      medico: elegir(medicos),
      fecha: fechaReceta,
      sucursal: elegir(sucursales),
      medicamentos: meds,
      diagnostico: elegir(diagnosticos)
    });
  }
  d.recetas.insertMany(documentos, { ordered: false });
  insertados += documentos.length;
  if (insertados % 2000 === 0 || insertados === TOTAL) {
    print("Insertadas " + insertados + " recetas...");
  }
}

print("Total en farmabajio.recetas: " + d.recetas.countDocuments({}));
print("Pacientes distintos (curp): " + d.recetas.distinct("paciente.curp").length);
