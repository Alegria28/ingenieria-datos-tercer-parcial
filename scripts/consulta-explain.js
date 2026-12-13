// Ejecuta la consulta por paciente y muestra executionStats.
// Uso: mongosh --quiet /scripts/consulta-explain.js
// Antes de crear el indice, el plan debe mostrar COLLSCAN.
// Despues de crearlo, debe mostrar IXSCAN sobre paciente.curp.

const ID_PACIENTE = 17;
const CURP = "FBAJ" + String(ID_PACIENTE).padStart(6, "0") + "HAGU" + String(ID_PACIENTE % 10000).padStart(4, "0");
const d = db.getSiblingDB("farmabajio");
const filtro = { "paciente.curp": CURP };

const indice = d.recetas.getIndexes().find((i) => i.name === "paciente_curp_1");
const explicacion = d.recetas.find(filtro).explain("executionStats");

function recolectarEtapas(plan, acumulado) {
  if (!plan) return acumulado;
  if (plan.stage) acumulado.push(plan.stage);
  recolectarEtapas(plan.inputStage, acumulado);
  (plan.inputStages || []).forEach((p) => recolectarEtapas(p, acumulado));
  (plan.shards || []).forEach((p) => recolectarEtapas(p, acumulado));
  return acumulado;
}

const stats = explicacion.executionStats || {};
const etapas = recolectarEtapas(explicacion.queryPlanner.winningPlan, []);

const salida = {
  consulta: filtro,
  indice_paciente_curp_presente: Boolean(indice),
  nReturned: stats.nReturned,
  totalDocsExamined: stats.totalDocsExamined,
  totalKeysExamined: stats.totalKeysExamined,
  executionTimeMillis: stats.executionTimeMillis,
  etapas_detectadas: etapas,
  usa_collscan: etapas.includes("COLLSCAN"),
  usa_ixscan: etapas.includes("IXSCAN"),
  winningPlan: explicacion.queryPlanner.winningPlan
};

print(JSON.stringify(salida, null, 2));
