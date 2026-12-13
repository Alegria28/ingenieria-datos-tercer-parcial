// Utilidades compartidas para resumir explain() en un cluster sharded.
// Se carga con load("/scripts/explain-comun.js").

globalThis.etapasPlan = function (plan, acumulado) {
  if (!plan) return acumulado;
  if (plan.stage) acumulado.push(plan.stage);
  globalThis.etapasPlan(plan.inputStage, acumulado);
  (plan.inputStages || []).forEach((p) => globalThis.etapasPlan(p, acumulado));
  return acumulado;
};

globalThis.resumirExplain = function (explicacion, consulta) {
  const qp = explicacion.queryPlanner || {};
  const es = explicacion.executionStats || {};
  const planMongos = qp.winningPlan || {};
  const planesShard = planMongos.shards || [];
  const nombresShard = planesShard.map((s) => s.shardName);

  const ejecucionPorShard = {};
  const ejecucionShards = (es.executionStages && es.executionStages.shards) || [];
  for (const e of ejecucionShards) {
    ejecucionPorShard[e.shardName] = {
      nReturned: e.nReturned,
      totalDocsExamined: e.totalDocsExamined,
      totalKeysExamined: e.totalKeysExamined,
      executionTimeMillis: e.executionTimeMillis,
      etapas: globalThis.etapasPlan(e.executionStages, [])
    };
  }

  const detalle = {};
  for (const nombre of nombresShard) {
    const plan = planesShard.find((s) => s.shardName === nombre);
    detalle[nombre] = {
      etapas_plan: plan ? globalThis.etapasPlan(plan.winningPlan, []) : [],
      ejecucion: ejecucionPorShard[nombre] || null
    };
  }

  return {
    consulta: consulta,
    etapa_mongos: planMongos.stage,
    shards_involucrados: nombresShard,
    nShards: nombresShard.length,
    nReturned: es.nReturned,
    totalDocsExamined: es.totalDocsExamined,
    totalKeysExamined: es.totalKeysExamined,
    executionTimeMillis: es.executionTimeMillis,
    detalle_por_shard: detalle
  };
};
