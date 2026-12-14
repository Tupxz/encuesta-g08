# EDAED_G08 — ¿Qué música guarda quien estudia más y saca mejores notas?

Trabajo final de **Estadística Descriptiva y Análisis Exploratorio de Datos (3006927)**, Universidad Nacional de Colombia, sede Medellín, semestre 2026-2. Grupo **G08**: Jerónimo Martinez Giraldo, Joseph Tomas López Ramírez, Valeria Mariam Pérez Gil y Santiago Tupaz Ramírez.

## Qué hay en esta carpeta

```
EDAED_G08/
├── .here                     archivo vacío: marca la raíz del proyecto para here()
├── correr_todo.R             reproduce todo, sin internet
├── R/
│   ├── 00_configuracion.R    paquetes, rutas, exclusiones y recodificaciones
│   ├── 01_leer_encuesta.R    limpia la encuesta y la lista de canciones; genera la bitácora CSV
│   ├── 02_descargar_apis.R   ÚNICO guion con internet: ReccoBeats, Deezer y MusicBrainz → datos/raw/
│   ├── 03_tabla_canciones.R  une los JSON crudos en una tabla por canción
│   ├── 04_tabla_personas.R   agrega por persona; ICC y Spearman-Brown
│   ├── 05_analisis.R         calidad de datos, univariado, bivariado, PCA, Spotify vs. declarada
│   └── 06_poster.R           arma poster/poster.html con las figuras y las cifras calculadas
├── datos/
│   ├── encuesta/             respuestas tal como salen de la hoja de Google (personas y canciones)
│   ├── raw/                  respuestas crudas de las API en JSON (no se editan nunca)
│   ├── codificacion/         codificación del grupo: idioma de cada canción y mapa de géneros
│   └── limpios/              tablas que generan los guiones (canción y persona)
├── resultados/               figuras (figuras/), cifras del póster (cifras.csv) y tablas de apoyo
├── reporte/                  analisis_paso_a_paso.qmd y .html: todo el análisis explicado paso a paso
├── bitacora/                 bitacora_recoleccion.csv + bitacora.md (preguntas fechadas y decisiones)
├── poster/                   poster.html, poster.pdf (90 × 120 cm), textos_poster.R, qr_repositorio.png
└── consentimientos/          un PDF firmado por persona (tienen nombres: no se publican)
```

> **En este repositorio** no están las respuestas de la encuesta (`datos/encuesta/*.csv`), las tablas por persona (`datos/limpios/`) ni los consentimientos, porque son datos de personas. Sí están el código, los JSON crudos de las API, la codificación del grupo, los resultados agregados, la bitácora, el documento paso a paso y el póster. El proyecto completo se entregó en UNVirtual como `EDAED_G08.zip`.

## Cómo reproducir

1. Descomprimir el zip y abrir la carpeta `EDAED_G08` (la que tiene `correr_todo.R`) en Positron o RStudio.
2. Instalar los paquetes una vez:
   `install.packages(c("here", "dplyr", "tidyr", "readr", "stringr", "purrr", "jsonlite", "httr2", "ggplot2", "patchwork", "scales", "forcats", "ggrepel", "base64enc"))`
3. Ejecutar `source("correr_todo.R")`. Corre los guiones 01, 03, 04, 05 y 06 a partir de los JSON guardados en `datos/raw/`, **sin internet**, y regenera todas las tablas, las figuras, `resultados/cifras.csv` y `poster/poster.html`.
4. Documento paso a paso: `quarto render reporte/analisis_paso_a_paso.qmd` (o el botón Render en Positron). Lee lo que generan los guiones; no usa internet.
5. PDF del póster: abrir `poster/poster.html` en Chrome → Imprimir → Guardar como PDF, márgenes "Ninguno" y "Gráficos de fondo" activado. El tamaño de 90 × 120 cm viene definido en la página.

`R/02_descargar_apis.R` solo hace falta para volver a pedir los datos a las API. Si un JSON ya existe, no lo vuelve a pedir. Hace pausas entre llamadas (`req_throttle`): MusicBrainz admite como máximo una consulta por segundo.

Todo número del póster sale de `resultados/cifras.csv` o de las tablas de `resultados/`; las frases de interpretación están en `poster/textos_poster.R`.

## Fuentes de cada métrica

| Métrica | Fuente | Cómo se consulta |
|---|---|---|
| Acústica, bailabilidad, energía, instrumentalidad, en vivo, volumen, voz hablada, tempo, valencia | ReccoBeats (no son los valores de Spotify) | `/v1/audio-features?ids=` con el ID de Spotify, en lotes de 40 |
| Popularidad (rank), BPM, duración, contenido explícito, fecha de lanzamiento | Deezer | `/track/isrc:<ISRC>`; las listas declaradas, con `/search` por título y artista y luego `/track/<id>` |
| Género (etiquetas) y país del artista principal | MusicBrainz | `/ws/2/artist?query=` (se acepta la coincidencia si el puntaje es ≥ 90) |
| Idioma | Codificación del grupo | `datos/codificacion/idioma.csv` |
| Sociodemográficas, horas de estudio, promedio | Encuesta propia | `datos/encuesta/` |

Si una canción no aparece en una fuente, queda como faltante; no se reemplaza a mano. Las listas declaradas no tienen ID de Spotify, así que no tienen rasgos de ReccoBeats.

## Uso de inteligencia artificial

Usamos **Claude (Anthropic)**. Nos ayudó a estudiar temas que no vimos a fondo en clase y que necesitábamos para el trabajo, sobre todo componentes principales (también ICC, Spearman-Brown e índice de Shannon). Nos ayudó a escribir el código de R que consulta las API (ReccoBeats, Deezer y MusicBrainz) y a escoger las gráficas más adecuadas para cada pregunta. También nos ayudó a programar la página de la encuesta, nos explicó cómo conectarla con Google Sheets mediante Google Apps Script y nos ayudó a encontrar Exportify, una aplicación de código abierto en GitHub que descarga las canciones de una lista de Spotify; en nuestro caso, los "Me gusta", de los que tomamos las 50 canciones agregadas más recientemente. Además, redactó borradores del póster, la bitácora y este README, y un primer borrador de la codificación del idioma, que revisamos. Las decisiones fueron del grupo: el tema, las preguntas, la población, qué respuestas excluir y la interpretación de los resultados. Verificamos a mano las exclusiones de la muestra (por ejemplo, confirmamos con quien reclutó a la persona que G08-P33 era una respuesta falsa) y probamos la encuesta antes de usarla.
