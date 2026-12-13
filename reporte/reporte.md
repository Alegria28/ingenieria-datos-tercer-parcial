<div class="portada">

<img class="logo" src="logo-uaa.png" alt="Escudo de la Universidad Autónoma de Aguascalientes">

<div class="linea1">UNIVERSIDAD AUTÓNOMA DE AGUASCALIENTES</div>
<div class="linea1">CENTRO DE CIENCIAS BÁSICAS</div>
<div class="linea1">Sistemas Electrónicos</div>
<div class="linea1">Ingeniería en Sistemas Computacionales</div>
<div class="linea1">Ingeniería de Datos I</div>
<div class="linea1">Examen Tercer Parcial</div>

<div class="etiqueta">Presenta:</div>
<div class="nombre">Eduardo Arturo Alegria Vela</div>

<div class="etiqueta">Docente:</div>
<div class="nombre">Gerardo Salazar Salazar</div>

<div class="etiqueta">Grupo:</div>
<div class="nombre">7º C</div>

<div class="etiqueta">Repositorio:</div>
<div class="repositorio">https://github.com/Alegria28/ingenieria-datos-tercer-parcial</div>

<div class="fecha">Aguascalientes, Ags. 13 de diciembre de 2026</div>

</div>

# I. Selección de modelos NoSQL

## 1. Dos ventajas y dos desventajas de NoSQL frente a una base relacional

Antes de comparar conviene separar dos cosas que suelen mezclarse: el **modelo de datos** y las **características operativas**. "NoSQL" no es una sola tecnología; agrupa documentos, clave-valor, columnas anchas y grafos, y cada uno resuelve un problema distinto. Por eso cada ventaja y cada desventaja las relaciono con una necesidad concreta de FarmaBajío.

| # | Tipo | Ventaja o desventaja | Ejemplo en FarmaBajío | Justificación |
|:--|:-----------|:---------------|:---------------------------|:-----------------------------------------|
| 1 | Ventaja | Esquema flexible: cada documento puede tener atributos distintos | El catálogo de productos: un medicamento necesita lote, caducidad y principio activo; un artículo de higiene necesita fragancia y presentación; un producto de bebé necesita rango de edad | En un modelo relacional esas diferencias obligan a tablas por categoría o a columnas vacías. Con documentos, cada categoría guarda solo los campos que le corresponden y agregar una categoría nueva no requiere migrar el esquema de toda la tienda |
| 2 | Ventaja | Escalabilidad horizontal y escrituras distribuidas | Los sensores de los refrigeradores de vacunas reportan temperatura cada 10 segundos en las tres sucursales; son 8,640 lecturas diarias por refrigerador | Un servidor relacional crece sobre todo verticalmente. Un clúster particionado reparte la carga de escritura entre varios nodos y permite crecer agregando servidores, que es justo lo que necesita un flujo continuo de lecturas |
| 3 | Desventaja | Menos garantías transaccionales entre entidades | La facturación: una venta debe descontar inventario, generar el folio fiscal y registrar el pago al mismo tiempo | Si esas tres operaciones no son atómicas, una falla a medio camino deja una venta cobrada sin inventario descontado. MongoDB tiene transacciones multi-documento, pero cuestan latencia y coordinación; en un modelo relacional eso ya viene resuelto |
| 4 | Desventaja | Duplicación de datos y consultas analíticas más costosas | El reporte mensual de ventas por sucursal y por categoría, o el detalle de una receta con los datos completos del médico | Al embeber datos se duplica información que hay que mantener sincronizada, y los cruces entre colecciones se resuelven en la aplicación, no con un `JOIN`. Para contabilidad eso complica los cierres y la auditoría |

En resumen: NoSQL conviene cuando el patrón de acceso está bien definido y el volumen crece, y conviene menos cuando la prioridad es la integridad entre muchas entidades y los reportes cambian constantemente, como en la contabilidad.

## 2. Modelo elegido para cada necesidad

| Necesidad | Modelo | ¿Por qué? |
|:-------------------|:----------------|:--------------------------------------------------------------|
| a) Carrito de compras del sitio web | Documentos | El carrito se lee y se escribe completo, siempre por su identificador de sesión o de usuario. Un documento con las líneas embebidas se obtiene en una sola lectura y se actualiza con un solo `update`; además se le puede poner TTL para borrar los carritos abandonados. Un esquema clave-valor también serviría, pero perdería la posibilidad de consultar el carrito por otros campos |
| b) Temperatura de refrigeradores de vacunas cada 10 segundos | Columnas anchas | Es una serie temporal con escrituras constantes y consultas por rango de tiempo y por sensor. El modelo de columnas anchas ordena los datos por partición y por tiempo, así que escribir es barato y leer "las últimas 24 horas del refrigerador 3" recorre solo esa partición, sin tocar el resto |
| c) Interacciones peligrosas entre medicamentos | Grafos | La relación entre fármacos es de muchos a muchos y lo que interesa es recorrerla: qué interactúa con qué y con qué intensidad. Un grafo responde en un recorrido lo que en tablas exigiría varios `JOIN` o búsquedas recursivas, y permite crecer agregando interacciones sin rediseñar |
| d) Catálogo de productos con categorías distintas | Documentos | Cada categoría tiene atributos propios y el producto se consulta como una unidad. Embeber las variantes y los atributos evita columnas nulas y permite mostrar la ficha completa con una sola lectura, que es el acceso dominante en el sitio |
| e) Facturación y contabilidad de la empresa | Relacional | Aquí manda la integridad: folios únicos, importes exactos con decimales, relación obligatoria entre factura, cliente y pago, y cierres que se auditan. Las transacciones ACID y las restricciones de integridad referencial son la herramienta correcta, y los reportes contables se resuelven con `JOIN` y agregaciones sobre datos normalizados |

Una misma necesidad podría admitir más de un modelo. En el carrito, por ejemplo, clave-valor es una alternativa válida si solo se accede por sesión; elegí documentos porque conserva esa lectura rápida y además deja consultar y auditar el contenido.

# II. Modelado, validación e índices

## 1. Diseño del documento de una receta

Una receta se consulta y se conserva como un documento completo: interesa saber quién la emitió, para quién y con qué indicaciones **en el momento en que se prescribió**, aunque después cambie el teléfono del paciente o el precio del medicamento. Por eso el diseño **embebe** una copia de los datos del paciente y del médico, y **embebe** el arreglo de medicamentos.

| Información | Decisión | Por qué |
|:-----------------------------|:----------------------|:-----------------------------------------------|
| Paciente (nombre, CURP, fecha de nacimiento, teléfono) | Se embebe como copia histórica | La receta debe conservar los datos que tenía al emitirse; si el paciente actualiza su teléfono, la receta anterior no debe cambiar. Además se evita una lectura extra en la consulta más frecuente |
| Médico (nombre, cédula, especialidad) | Se embebe como copia histórica | Se consulta junto con la receta y cambia poco. La cédula se conserva tal como estaba al firmar |
| Medicamentos (nombre, dosis, cantidad, instrucciones) | Arreglo embebido | Siempre se leen con la receta y son pocos por documento; separarlos obligaría a una segunda consulta para mostrar algo que se usa como una unidad |
| Catálogo de fármacos y precios | Otra colección | Es información compartida por miles de recetas, con precios y presentaciones que cambian. Duplicarla en cada receta generaría datos inconsistentes |
| Pacientes y médicos maestros | Otras colecciones | Sirven para el registro y la búsqueda general, pero la receta no depende de ellos para mostrar su contenido histórico |
| Sucursal | Se guarda el nombre | Es un catálogo muy pequeño y estable; con el nombre basta para el reporte y evita una referencia extra |

La decisión de fondo es **embeber lo que se lee junto y referenciar lo que se comparte**. El límite práctico es el tamaño del documento (16 MB en MongoDB): un arreglo de medicamentos no puede crecer sin control, y aquí está acotado porque una receta real tiene pocos fármacos.

Documento real generado por el script de carga:

```javascript
{
  folio: 'REC-EDU-000001',
  paciente: {
    nombre: 'Raul Ramirez Gonzalez',
    curp: 'FBAJ000000HAGU0000',
    fechaNacimiento: ISODate('1961-07-18T00:00:00.000Z'),
    telefono: '4491366764'
  },
  medico: {
    nombre: 'Dra. Rosa Ibarra',
    cedula: '5678901',
    especialidad: 'Medicina Interna'
  },
  fecha: ISODate('2025-04-30T00:00:00.000Z'),
  sucursal: 'Jalisco',
  medicamentos: [
    {
      nombre: 'Losartan 50 mg',
      dosis: '1 tableta cada 24 h',
      cantidad: 2,
      instrucciones: 'No exceder la dosis'
    }
  ],
  diagnostico: 'Alergia estacional'
}
```

![Conteo de recetas y documento de ejemplo](../evidencias/capturas/II-01-recetas.png)

La base se creó con 10,000 recetas repartidas entre 2,000 pacientes distintos (cinco recetas por paciente) en las tres sucursales.

## 2. Validación de la colección con `$jsonSchema`

Para que MongoDB no acepte una receta incompleta, la colección se creó con un validador `$jsonSchema`, `validationLevel: "strict"` y `validationAction: "error"`. El validador exige `folio`, `paciente`, `medico`, `fecha`, `sucursal` y `medicamentos`; dentro de `paciente` exige `nombre` y `curp`; dentro de cada medicamento exige `nombre` y `dosis`; y `medicamentos` debe tener al menos un elemento (`minItems: 1`).

Para demostrar que funciona se intentaron insertar tres documentos inválidos: una receta sin paciente, una sin medicamentos y una con el arreglo de medicamentos vacío.

![Rechazo de recetas incompletas con código 121](../evidencias/capturas/II-02-validacion.png)

Los tres intentos fueron rechazados con **código 121** (`DocumentValidationFailure`) y la colección siguió con 10,000 documentos: ninguno quedó almacenado. Lo importante es que el rechazo ocurre **en el servidor**, no solo en la aplicación: aunque otro programa o una consola se conectara directamente a la base, seguiría sin poder guardar una receta incompleta.

La limitación es que `$jsonSchema` valida estructura y tipos, no reglas de negocio. No puede comprobar que la CURP exista en otra colección, que el médico esté dado de alta o que la dosis sea compatible con el peso del paciente; eso se resuelve en la aplicación o con validaciones adicionales.

## 3. Carga de 10,000 recetas e índice por paciente

El generador usa la semilla `202612061` y produce 10,000 recetas de 2,000 pacientes. La consulta de comparación busca la CURP sintética `FBAJ000017HAGU0017`, que corresponde a cinco recetas.

Primero se dejó la colección sin el índice sobre `paciente.curp`:

![Colección sin el índice de paciente](../evidencias/capturas/II-03-indice-eliminado.png)

Después se midió la consulta con `explain("executionStats")`:

![Consulta antes de crear el índice](../evidencias/capturas/II-04-explain-antes.png)

Se creó el índice sobre `paciente.curp`:

![Creación del índice paciente_curp_1](../evidencias/capturas/II-05-indice-creado.png)

Y se repitió exactamente la misma consulta:

![La misma consulta después de crear el índice](../evidencias/capturas/II-06-explain-despues.png)

| Métrica | Antes del índice | Después del índice |
|:-------------------------------------------|:---------------------------|:---------------------------|
| `nReturned` | 5 | 5 |
| `totalDocsExamined` | 10,000 | 5 |
| `totalKeysExamined` | 0 | 5 |
| `executionTimeMillis` | 3 | 0 |
| Etapa principal | `COLLSCAN` | `FETCH` + `IXSCAN` |

**Qué cambió.** Sin índice, MongoDB no tiene forma de saber en qué documento está esa CURP, así que recorre la colección completa (`COLLSCAN`) y aplica el filtro documento por documento: examina los 10,000 y devuelve 5. Con el índice sobre `paciente.curp`, el motor busca la CURP en una estructura ordenada, localiza las cinco entradas (`totalKeysExamined: 5`) y solo trae esos cinco documentos (`totalDocsExamined: 5`). La consulta devuelve lo mismo, pero deja de leer 9,995 documentos que no le sirven.

Los tiempos son de una sola ejecución en este equipo y no deben tomarse como un *benchmark*: lo estructural es el cambio de `COLLSCAN` a `IXSCAN` y la reducción de documentos examinados, que se mantiene aunque el equipo sea más lento o más rápido.

**El costo.** El índice ocupa espacio en disco y hay que actualizarlo en cada inserción o actualización de `paciente.curp`, así que las escrituras se vuelven un poco más caras. Tampoco ayuda en búsquedas por campos que no incluye: una consulta por `sucursal` o por rango de fechas seguiría recorriendo la colección y necesitaría su propio índice.

# III. Replica set

## 1. Montaje y estado de los tres servidores

El entorno levanta tres contenedores (`fb-edu-rs1`, `fb-edu-rs2` y `fb-edu-rs3`), cada uno con un `mongod` en modo `--replSet rs0`. El conjunto se inicializó con los hosts internos `rs1:27017`, `rs2:27017` y `rs3:27017`, todos con la misma prioridad.

| Miembro | Contenedor | Puerto local | Rol al inicio |
|:--------------------------|:------------------------|:---------------|:---------------------------------|
| `rs1:27017` | `fb-edu-rs1` | 27101 | PRIMARY |
| `rs2:27017` | `fb-edu-rs2` | 27102 | SECONDARY |
| `rs3:27017` | `fb-edu-rs3` | 27103 | SECONDARY |

![Estado inicial del replica set](../evidencias/capturas/III-01-estado.png)

El primario es el único que acepta escrituras; los secundarios copian su *oplog* y aplican las operaciones para mantenerse al día. Los tres guardan la misma información, y esa copia es justamente lo que permite sobrevivir a la caída de un servidor. Como el conjunto tiene tres miembros, la mayoría es **2**: para elegir un primario y para confirmar una escritura con `writeConcern: "majority"` se necesitan al menos dos nodos de acuerdo.

## 2. Escritura en el primario y lectura en un secundario

Se insertaron 30 recetas (`REC-EDU-RS-0001` a `REC-EDU-RS-0030`) en el primario. Después se leyó directamente de `rs2` usando `directConnection=true` y `readPreference=secondary`, para asegurar que la lectura saliera del secundario y no del primario.

![Inserción de 30 recetas en el primario](../evidencias/capturas/III-02-insercion-primario.png)

![Lectura de las mismas recetas desde el secundario rs2](../evidencias/capturas/III-03-replicacion-secundario.png)

El secundario respondió `es_primario: false` y mostró las **30 recetas**, incluida la receta testigo `REC-EDU-RS-0001`. Eso demuestra que la escritura del primario se replicó. La replicación es asíncrona: el secundario aplica lo que recibe del *oplog* con un pequeño retraso, y por eso una lectura en secundario puede devolver datos un poco atrasados; en este caso el retraso fue de menos de un segundo y la lectura ya era consistente.

## 3. Caída del primario, elección y reincorporación

El script identificó el primario (`rs1`), lo detuvo con `docker compose stop` y sondeó cada 250 ms a qué miembro apuntaba el conjunto.

![Failover: nuevo primario y tiempo de detección](../evidencias/capturas/III-04-failover.png)

| Evento | Resultado |
|:------------------------------------------------------|:-------------------------------------------|
| Primario antes de la prueba | `rs1:27017` |
| Acción | `docker compose stop` sobre `mongo1` |
| Nuevo primario | `rs2:27017` |
| Tiempo hasta detectar el nuevo primario | **303 ms** |
| Escritura en el nuevo primario | Correcta; total de recetas 31 |
| Estado de `rs1` al reiniciarse | **SECONDARY** |

Cuando `rs1` dejó de responder, `rs2` y `rs3` notaron su ausencia y, al seguir siendo mayoría (2 de 3), eligieron un nuevo primario. En esta ejecución ganó `rs2` y el conjunto siguió aceptando escrituras: se insertó una receta más y el total pasó de 30 a 31.

![Reincorporación de rs1 como secundario](../evidencias/capturas/III-05-reincorporacion.png)

Al volver a encender `rs1` **regresó como secundario**, no como primario. La razón es que los tres miembros tienen la misma prioridad y ya existía un primario estable: un nodo que se reincorpora se sincroniza con el primario vigente y no provoca una elección nueva. Solo sería primario otra vez si el primario actual fallara y la elección lo eligiera, o si tuviera una prioridad mayor configurada.

El tiempo de 303 ms es el tiempo de **detección** con un sondeo cada 250 ms y una conexión `mongosh` por sondeo; no es el tiempo interno exacto de la elección, y es propio de esta ejecución en este equipo.

## 4. Si se apagan dos de los tres servidores

No se puede seguir guardando información. Con tres miembros la mayoría es **2**, y si dos están apagados solo queda uno: ese nodo no puede elegirse primario porque no reúne mayoría, y tampoco puede confirmar una escritura con `writeConcern: "majority"`. El conjunto queda sin primario y las escrituras fallan.

La distinción importante es entre **lectura y escritura**. Si el nodo que queda era secundario, puede seguir respondiendo lecturas si la política de lectura lo permite; si era el primario, al perder la mayoría se degrada y deja de aceptar escrituras. En ambos casos la base deja de recibir datos nuevos, y esa es la razón por la que un replica set de producción no se monta con dos nodos: con dos, la caída de uno rompe la mayoría y no hay tolerancia real a fallos.

# IV. Sharding

## 1. Componentes del clúster

El clúster se levanta con dos shards, un servidor de configuración y un `mongos`:

| Componente | Contenedor | Función | Puerto local |
|:-------------|:------------------|:---------------------------------------------------|:--------------:|
| Router | `fb-edu-mongos` | Recibe las consultas del cliente, decide a qué shard mandarlas y fusiona los resultados | 27200 |
| Config server | `fb-edu-cfg1` (`cfgrs`) | Guarda los metadatos: qué shards existen, qué rangos de la *shard key* tiene cada uno y el estado del balanceador | 27201 |
| Shard 1 | `fb-edu-shard1` (`shard1rs`) | Almacena una parte de la colección | 27211 |
| Shard 2 | `fb-edu-shard2` (`shard2rs`) | Almacena la otra parte | 27212 |

`mongos` **no guarda datos**: es el punto de entrada que traduce una consulta en un plan de ejecución sobre los shards. El config server **no guarda ventas**: guarda el mapa que permite saber dónde está cada cosa; sin él, `mongos` no sabría a quién preguntar. Los shards son los que **almacenan** los documentos.

Cada shard y el config server son replica sets de **un solo miembro**, que es el mínimo que exige MongoDB 7.0 para sharding. Es una configuración de laboratorio y no tolera fallos: en producción cada componente necesita al menos tres miembros.

![Estado del clúster: dos shards registrados](../evidencias/capturas/IV-01-cluster.png)

## 2. Colección de ventas, carga y distribución

La colección `farmabajio.ventas` se creó con *shard key* `{ folio: "hashed" }` y se cargaron **50,000 ventas** con folio, sucursal, fecha, cliente y total, insertadas a través de `mongos`. Las sucursales son Aguascalientes, Zacatecas y Jalisco.

| Shard | Documentos | Porcentaje | Chunks | Tamaño |
|:-------------------|:-----------------|:----------------|:-----------|:---------------------------------------|
| `shard1rs` | 24,902 | 49.8 % | 2 | 4.04 MiB |
| `shard2rs` | 25,098 | 50.2 % | 2 | 4.07 MiB |
| **Total** | **50,000** | **100 %** | **4** | **8.12 MiB** |

![Distribución real reportada por mongos](../evidencias/capturas/IV-02-distribucion.png)

La distribución no se forzó a 50/50: es el resultado de la función *hash* sobre el folio y del reparto de *chunks*. El hash convierte cada folio en un valor pseudoaleatorio, así que dos folios consecutivos pueden caer en shards distintos. Los documentos no quedan exactamente 25,000 y 25,000 porque el balanceador mueve *chunks* completos, no documentos sueltos, y porque los conteos se toman en un momento dado; con cuatro *chunks* de tamaño parecido, la diferencia de 196 documentos es normal. Si un shard concentrara casi todos los documentos, habría que revisar si la *shard key* tiene poca cardinalidad, si el balanceador está detenido o si la carga se hizo toda antes de que el reparto terminara.

## 3. Consulta por folio frente a consulta por sucursal

Se ejecutaron dos consultas con `explain("executionStats")` a través de `mongos`: una por folio (la *shard key*) y otra por sucursal, campo que no forma parte de la clave.

| Consulta | Etapa en mongos | Shards | Devueltos | Docs. exam. | Claves exam. | Tiempo |
|:------------------------------|:--------------|:--------|:--------|:----------|:---------|:--------------:|
| `{ folio: "FBAJ-EDU-000001" }` | `SINGLE_SHARD` | 1 (`shard2rs`) | 1 | 1 | 1 | 0 ms |
| `{ sucursal: "Aguascalientes" }` | `SHARD_MERGE` | 2 | 16,665 | 50,000 | 0 | 12 ms |

![Consulta dirigida por folio](../evidencias/capturas/IV-03-explain-folio.png)

En la consulta por folio, `mongos` calcula el hash del valor y sabe exactamente en qué *chunk* y en qué shard está el documento: manda la consulta a un solo shard y ese shard la resuelve con el índice `folio_hashed`, examinando una sola clave. Es una **consulta dirigida** (*targeted*).

![Consulta de dispersión por sucursal](../evidencias/capturas/IV-04-explain-sucursal.png)

En la consulta por sucursal, `sucursal` no está en la *shard key*, así que `mongos` no puede descartar ningún shard: envía la consulta a los **dos**, cada uno recorre su parte de la colección con `COLLSCAN` (24,902 + 25,098 = 50,000 documentos examinados) y `mongos` fusiona y ordena los resultados (`SHARD_MERGE`). Es una **consulta de dispersión** (*scatter-gather*), y por eso devuelve 16,665 documentos pero tiene que leer los 50,000.

La diferencia se debe únicamente a la *shard key*. Si la búsqueda más común fuera "ventas de una sucursal en un rango de fechas", convendría una clave compuesta como `{ sucursal: 1, fecha: 1 }`, que permitiría dirigir la consulta a un solo shard y recorrer solo el rango de fechas.

# V. Elección de la shard key

## 1. Evaluación de los campos candidatos

La búsqueda más común de FarmaBajío es **"las ventas de una sucursal en un rango de fechas"**, así que ese patrón manda en la decisión. Una *shard key* se evalúa con cuatro criterios que pueden entrar en conflicto: **cardinalidad** (cuántos valores distintos hay), **frecuencia** (qué tan repetido es un valor), **monotonicidad** (si los valores nuevos crecen siempre hacia un extremo) y **cobertura de la consulta** (si la búsqueda más común incluye la clave).

| Campo | ¿Buena shard key? | ¿Por qué? |
|:-------------------|:------------------|:-------------------------------------------------------------|
| `sucursal` | No | Solo tiene tres valores, uno por sucursal. La cardinalidad es demasiado baja: como máximo se pueden repartir tres grupos de datos, y los *chunks* no se pueden dividir por debajo de un valor de la clave. Además, una sucursal con más ventas concentraría la mayor parte de la carga en un shard, y la consulta por rango de fechas dentro de la sucursal seguiría recorriendo todo el shard |
| `fecha` | No, por sí sola | Tiene buena cardinalidad, pero es monótona: todas las ventas nuevas caen en el mismo rango (el día actual), así que las escrituras se concentran siempre en el último *chunk*, que se convierte en un punto caliente. Además la consulta por sucursal no se podría dirigir |
| `cliente` | No | La consulta más común no filtra por cliente, así que no permitiría consultas dirigidas. Su distribución sería irregular (hay clientes con muchas compras y otros con una) y generaría *chunks* de tamaños muy distintos |
| `sucursal` y `fecha` juntos | Sí | Es la mejor opción para este caso: la consulta más común incluye ambos campos, así que `mongos` puede dirigirla a un solo shard y recorrer únicamente el rango de fechas. El prefijo `sucursal` reparte las escrituras entre tres grupos y la `fecha` refina el rango. Aun así la cardinalidad del prefijo es baja, así que conviene vigilar el tamaño de los *chunks* y, si hace falta, usar un rango de fechas con granularidad de día |

## 2. El folio incremental como shard key por rangos

El folio siempre va en aumento. Si se usa como *shard key* **por rangos**, los folios nuevos caen siempre en el último rango de la clave, así que todas las inserciones recientes llegan al mismo *chunk* y, por lo tanto, al mismo shard. Ese shard se convierte en un **punto caliente** (*hotspot*): recibe toda la carga de escritura mientras los demás solo tienen datos antiguos y casi no trabajan. El balanceador no lo resuelve, porque no puede mover *chunks* que están recibiendo escrituras todo el tiempo, y el rendimiento del clúster queda limitado por un solo servidor.

Con **hash** el problema se invierte: el valor se transforma en un número pseudoaleatorio, las escrituras se reparten entre todos los shards y se elimina el punto caliente. El costo es que se pierde la localidad por rango: una consulta como "los folios de la semana pasada" ya no puede ir a un solo shard, porque folios consecutivos quedan dispersos, y tendría que visitar todos.

Por eso el criterio es: si el acceso dominante es por rangos, conviene una clave por rangos con buena cardinalidad; si el acceso dominante es por igualdad y hay que repartir escrituras, conviene el hash. En este caso, con la búsqueda por sucursal y fecha, una clave compuesta por rangos es mejor que el folio por rangos o por hash.

# Conclusiones

- La decisión más difícil fue el modelado de la receta: embeber datos del paciente y del médico duplica información, pero conserva el valor histórico que la receta necesita. Entendí que en MongoDB el esquema se diseña a partir de las consultas, no de las entidades.
- El índice no hizo que la consulta "encontrara mejor" los datos: cambió el trabajo del motor. Pasar de examinar 10,000 documentos a examinar 5 es una diferencia estructural, y el tiempo de 3 ms a 0 ms solo la refleja en este equipo.
- Un replica set traslada la complejidad a la operación: la elección de primario, la mayoría y el estado de los nodos importan tanto como la consulta. Un failover de 303 ms se ve bien, pero solo funciona porque hay tres nodos y la mayoría se mantiene.
- El sharding no mejora nada por sí solo: la *shard key* decide el rendimiento. Con `{ folio: "hashed" }` las escrituras se reparten bien, pero la consulta más común del negocio sigue recorriendo los dos shards; una clave compuesta por sucursal y fecha habría sido mejor para ese patrón.
- En producción cambiaría tres cosas: réplicas de tres miembros por componente, índices pensados para las consultas reales y monitoreo de *chunks* y del balanceador. En el laboratorio los shards de un solo miembro son el mínimo técnico, no una configuración recomendable.
