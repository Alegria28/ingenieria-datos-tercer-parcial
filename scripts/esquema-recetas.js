// Esquema compartido por la coleccion farmabajio.recetas.
// Se expone en globalThis para poder cargarse con load() desde mongosh.

globalThis.validadorRecetas = {
  bsonType: "object",
  required: ["folio", "paciente", "medico", "fecha", "sucursal", "medicamentos"],
  additionalProperties: true,
  properties: {
    folio: { bsonType: "string", minLength: 1 },
    paciente: {
      bsonType: "object",
      required: ["nombre", "curp"],
      properties: {
        nombre: { bsonType: "string", minLength: 2 },
        curp: { bsonType: "string", minLength: 12 },
        fechaNacimiento: { bsonType: "date" },
        telefono: { bsonType: "string" }
      }
    },
    medico: {
      bsonType: "object",
      required: ["nombre", "cedula"],
      properties: {
        nombre: { bsonType: "string", minLength: 2 },
        cedula: { bsonType: "string", minLength: 4 },
        especialidad: { bsonType: "string" }
      }
    },
    fecha: { bsonType: "date" },
    sucursal: {
      bsonType: "string",
      enum: ["Aguascalientes", "Zacatecas", "Jalisco"]
    },
    medicamentos: {
      bsonType: "array",
      minItems: 1,
      items: {
        bsonType: "object",
        required: ["nombre", "dosis"],
        properties: {
          nombre: { bsonType: "string", minLength: 1 },
          dosis: { bsonType: "string", minLength: 1 },
          cantidad: { bsonType: "int", minimum: 1 },
          instrucciones: { bsonType: "string" }
        }
      }
    },
    diagnostico: { bsonType: "string" }
  }
};
