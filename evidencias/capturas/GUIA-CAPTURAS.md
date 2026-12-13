# Guía de capturas de pantalla

Las capturas del reporte se generaron en una terminal real (`xterm`) sobre un servidor gráfico virtual (`Xvfb`) y se guardaron en `evidencias/capturas/` con el nombre que se indica en cada tabla. Cada imagen muestra el comando ejecutado y su salida, tomada en la misma sesión.

Si necesitas rehacer alguna captura en tu propio equipo, estos son los comandos y lo que debe aparecer en cada una.

## Reglas

- La captura debe mostrar **el comando ejecutado y su salida** en la misma imagen.
- Usa una terminal legible: fuente de al menos 12 px, fondo claro u oscuro uniforme.
- Guarda cada archivo en `evidencias/capturas/` con el nombre indicado.
- No edites la imagen ni recortes la salida que demuestra el resultado.
- En Linux con Wayland puedes usar `grim`; con GNOME, `spectacle`; con X11, `import` o `scrot`.

## Sección II — modelado, validación e índices

| Archivo sugerido | Comando exacto | Qué debe aparecer |
|---|---|---|
| `II-01-documento.png` | `make up-standalone` y luego `docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml exec -T mongo mongosh --quiet /scripts/conteo-recetas.js` | Total de 10,000 recetas, un documento completo y las opciones del validador |
| `II-02-validacion.png` | `docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml exec -T mongo mongosh --quiet /scripts/validacion-recetas.js` | Rechazos con `codigo: 121` para los tres casos y `RESULTADO: OK` |
| `II-03-explain-antes.png` | `docker compose -p farmabajio-eduardo-standalone -f infraestructura/standalone/compose.yaml exec -T mongo mongosh --quiet /scripts/consulta-explain.js` (sin índice) | `"usa_collscan": true`, `totalDocsExamined` cercano a 10,000 |
| `II-04-explain-despues.png` | Crear el índice y repetir la consulta | `"usa_ixscan": true`, `totalDocsExamined` igual a los documentos devueltos |

## Sección III — replica set

| Archivo sugerido | Comando exacto | Qué debe aparecer |
|---|---|---|
| `III-01-estado.png` | `docker compose -p farmabajio-eduardo-replica-set -f infraestructura/replica-set/compose.yaml exec -T mongo1 mongosh --quiet /scripts/estado-replica.js` | Tres miembros con estados PRIMARY/SECONDARY y el campo `primario_actual` |
| `III-02-replicacion.png` | `bash scripts/probar-replicacion.sh` | `servidor_que_respondio`, `es_primario: false`, 30 recetas y el folio testigo |
| `III-03-failover.png` | `bash scripts/probar-failover.sh` | Tiempo en milisegundos, nuevo primario, escritura OK y estado final del primario anterior |

## Sección IV — sharding

| Archivo sugerido | Comando exacto | Qué debe aparecer |
|---|---|---|
| `IV-01-cluster.png` | `docker compose -p farmabajio-eduardo-sharding -f infraestructura/sharding/compose.yaml exec -T mongos mongosh --quiet /scripts/estado-cluster.js` | Dos shards registrados, base `farmabajio`, colección sharded y balanceador |
| `IV-02-distribucion.png` | `bash scripts/verificar-sharding.sh` | Total 50,000, conteo por shard, consistencia y distribución |
| `IV-03-explain-folio.png` | Ver `evidencias/logs/seccion-IV-04-explain-folio.json` y repetir el comando | `"nShards": 1`, `SINGLE_SHARD` |
| `IV-04-explain-sucursal.png` | Ver `evidencias/logs/seccion-IV-05-explain-sucursal.json` y repetir el comando | `"nShards": 2`, `SHARD_MERGE` y `COLLSCAN` en ambos shards |

## Cómo capturar en Linux

```bash
# Wayland (Sway/Hyprland/GNOME con grim)
grim evidencias/capturas/III-03-failover.png

# GNOME
spectacle -b -o evidencias/capturas/III-03-failover.png

# X11
import evidencias/capturas/III-03-failover.png
```

Si tu terminal no permite capturar el comando y la salida juntos, ejecuta `script -q -c "<comando>" evidencias/capturas/<nombre>.txt` y adjunta también el archivo de texto; no simules la imagen.
