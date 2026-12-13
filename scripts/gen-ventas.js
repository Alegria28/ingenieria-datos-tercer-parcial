// Genera 50,000 ventas sinteticas y las inserta a traves de mongos.
// Semilla fija y exclusiva de Eduardo. Datos ficticios.
// Ejecutar en el contenedor mongos.

const SEMILLA = 202612061;
const TOTAL = 50000;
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
const pad = (n, ancho) => String(n).padStart(ancho, "0");

const sucursales = ["Aguascalientes", "Zacatecas", "Jalisco"];
const nombres = ["Ana", "Luis", "Maria", "Jorge", "Sofia", "Carlos", "Elena", "Miguel",
  "Lucia", "Diego", "Fernanda", "Ricardo", "Paola", "Alberto", "Daniela", "Hector"];
const apellidos = ["Garcia", "Lopez", "Martinez", "Hernandez", "Perez", "Gonzalez",
  "Rodriguez", "Sanchez", "Ramirez", "Torres", "Vazquez", "Flores"];

const d = db.getSiblingDB("farmabajio");
const previo = d.ventas.countDocuments({});
d.ventas.drop();
print("Coleccion ventas reiniciada (documentos previos: " + previo + ").");

sh.enableSharding("farmabajio");
sh.shardCollection("farmabajio.ventas", { folio: "hashed" });
print("Coleccion farmabajio.ventas creada con shard key { folio: 'hashed' }.");

let insertados = 0;
for (let inicio = 0; inicio < TOTAL; inicio += LOTE) {
  const documentos = [];
  const fin = Math.min(inicio + LOTE, TOTAL);
  for (let i = inicio; i < fin; i++) {
    const fecha = new Date(Date.UTC(2026, 0, 1) + Math.floor(rnd() * 330) * 86400000);
    documentos.push({
      folio: "FBAJ-EDU-" + pad(i + 1, 6),
      sucursal: elegir(sucursales),
      fecha: fecha,
      cliente: {
        id: "CLI-" + pad(1 + Math.floor(rnd() * 8000), 5),
        nombre: elegir(nombres) + " " + elegir(apellidos) + " " + elegir(apellidos)
      },
      total: Number((50 + rnd() * 4950).toFixed(2))
    });
  }
  d.ventas.insertMany(documentos, { ordered: false });
  insertados += documentos.length;
  if (insertados % 10000 === 0 || insertados === TOTAL) {
    print("Insertadas " + insertados + " ventas...");
  }
}

print("Total en farmabajio.ventas: " + d.ventas.countDocuments({}));
print("Folio minimo: " + d.ventas.find().sort({ folio: 1 }).limit(1).toArray()[0].folio);
print("Folio maximo: " + d.ventas.find().sort({ folio: -1 }).limit(1).toArray()[0].folio);
