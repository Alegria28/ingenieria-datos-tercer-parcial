# Ingeniería de Datos I — Tercer parcial

**Estudiante:** Eduardo Arturo Alegria Vela
**Institución:** Universidad Autónoma de Aguascalientes — Centro de Ciencias Básicas
**Materia:** Ingeniería de Datos I — 7.º C — Agosto–Diciembre
**Profesor:** Gerardo Salazar Salazar
**Fecha del examen:** 06/12/2026

Laboratorio reproducible del caso **FarmaBajío** para resolver las cinco secciones del examen de MongoDB: selección de modelos NoSQL, modelado y validación, replica set y sharding.

> Este repositorio contiene la infraestructura, los scripts, las evidencias y el reporte del examen. El reporte completo está en `reporte/reporte.pdf` y su fuente en `reporte/reporte.md`.

## Requisitos

- Linux con Docker Engine 24 o superior y el plugin `docker compose` (v2).
- Bash 5 o superior.
- `make` (opcional, pero recomendado).
- Para regenerar el PDF: `pandoc`, `weasyprint` o `nix-shell` (el script usa `nix-shell -p pandoc python3Packages.weasyprint` si no están instalados).

No se requiere instalar MongoDB en el anfitrión: todo corre en contenedores. La imagen está fijada en **`mongo:7.0.14`**.

## Inicio rápido

```bash
make up-standalone     # MongoDB standalone + base farmabajio + validador
make seccion-ii        # 10,000 recetas, validación y explain antes/después del índice
make seccion-iii       # replica set de 3 miembros, replicación y failover medido
make seccion-iv        # 2 shards + config server + mongos, 50,000 ventas
make status
make down              # detiene sin borrar datos
```

Para ejecutar todo de una vez y guardar las evidencias:

```bash
make evidencias
```

Las evidencias quedan en `evidencias/logs/`. La guía de capturas está en `evidencias/capturas/GUIA-CAPTURAS.md`.

## Puertos (solo en 127.0.0.1)

| Entorno | Componente | Puerto anfitrión |
|---|---|---|
| Standalone | mongod | 27017 |
| Replica set | rs1 / rs2 / rs3 | 27101 / 27102 / 27103 |
| Sharding | mongos | 27200 |
| Sharding | config server | 27201 |
| Sharding | shard1 / shard2 | 27211 / 27212 |

Todos los puertos se publican exclusivamente en `127.0.0.1` para no exponer MongoDB a la red local.

## Estructura

```text
.
├── Makefile
├── README.md
├── infraestructura/
│   ├── standalone/compose.yaml
│   ├── replica-set/compose.yaml
│   └── sharding/compose.yaml
├── scripts/
│   ├── lib.sh
│   ├── esquema-recetas.js
│   ├── gen-recetas.js
│   ├── validacion-recetas.js
│   ├── gen-ventas.js
│   ├── inicializar-*.js
│   ├── explain-*.js
│   ├── probar-failover.sh
│   └── ...
├── evidencias/
│   ├── logs/
│   └── capturas/
└── reporte/
    ├── reporte.md
    ├── estilo.css
    └── reporte.pdf
```

## Decisiones técnicas

- **Versión única de MongoDB:** `mongo:7.0.14` en los tres entornos. Evita diferencias de comportamiento entre secciones y es una versión estable con soporte para `$jsonSchema`, sharding con `hashed` y replica sets.
- **Proyectos Compose independientes:** cada entorno tiene su propio nombre de proyecto, red y volúmenes. Se pueden levantar y destruir por separado sin afectar a los demás.
- **Réplica set de laboratorio:** los shards y el config server usan replica sets de **un solo miembro**. Es el mínimo que exige MongoDB 7.0 para un clúster con sharding, pero **no ofrece tolerancia a fallos**; en producción se requieren al menos tres miembros por componente.
- **Datos sintéticos y reproducibles:** semilla fija `202612061` en `gen-recetas.js` y `gen-ventas.js`. Los nombres, CURP, teléfonos y clientes son ficticios.
- **Validación en el servidor:** `$jsonSchema` con `validationLevel: "strict"` y `validationAction: "error"`; MongoDB rechaza documentos incompletos con código 121.
- **Índice de paciente:** `{ "paciente.curp": 1 }`, nombre `paciente_curp_1`. La consulta compara `COLLSCAN` contra `IXSCAN` con `explain("executionStats")`.
- **Failover medido:** se detiene el contenedor del primario con `docker compose stop` y se sondea `hello.primary` cada 250 ms desde otro miembro. El tiempo incluye el apagado ordenado y la elección; no se presupone un valor.
- **Shard key:** `{ folio: "hashed" }`. La consulta por folio es dirigida; la consulta por sucursal requiere scatter-gather. La distribución real se obtiene contando documentos en cada shard, no se estima.

## Seguridad y limpieza

- No se ejecuta `docker system prune` ni se eliminan recursos ajenos.
- `make clean` elimina únicamente los contenedores, redes y volúmenes con prefijo `fb-edu-`.
- No hay credenciales ni secretos: MongoDB se ejecuta sin autenticación y escucha solo en `127.0.0.1`, como corresponde a un laboratorio local.
- Los datos de prueba no corresponden a personas reales.

## Estado del repositorio

El proyecto está publicado en GitHub: `https://github.com/Alegria28/ingenieria-datos-tercer-parcial`. La misma URL aparece en la portada del reporte.

## Reporte

```bash
make reporte
```

Genera `reporte/reporte.pdf` a partir de `reporte/reporte.md` y `reporte/estilo.css` (pandoc + weasyprint, o nix-shell si no están instalados). Las capturas de pantalla que aparecen en el reporte están en `evidencias/capturas/`.
