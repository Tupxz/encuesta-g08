# Bitácora de recolección y decisiones — Grupo G08

Trabajo final de Estadística Descriptiva y Análisis Exploratorio de Datos (3006927), UNAL Medellín, 2026-2.
La tabla `bitacora_recoleccion.csv` tiene una fila por cada envío de la encuesta: código, fecha y hora de envío, encuestador, vía (Spotify o declarada), número de canciones, si entra al análisis y el motivo cuando no entra. La genera `R/01_leer_encuesta.R`.

## Preguntas iniciales (registradas el 2 de diciembre de 2026, antes de la primera encuesta real)

Entregadas en la actividad "Preguntas para el trabajo final" de UNVirtual (documento `preguntas_G08`).

- **General:** ¿Qué música guarda quien estudia más y saca mejores notas? ¿Cómo se relacionan las horas de estudio y el promedio académico con los géneros y rasgos de la música favorita de estudiantes universitarios, en distintos contextos socioeconómicos?
- **P1.** ¿Cambia la mezcla de géneros de la lista de favoritas según las horas de estudio a la semana?
- **P2.** ¿Quienes tienen mayor promedio académico guardan música más instrumental, con menos voz hablada o de menor energía?
- **P3.** ¿La diversidad de géneros de la lista (índice de Shannon sobre 30 canciones) se relaciona con el promedio, y esa relación cambia según el área de la carrera?
- **P4.** ¿Las relaciones anteriores cambian entre quienes trabajan y quienes solo estudian?

## Cambios después de empezar la recolección

| Fecha | Cambio | Motivo |
|---|---|---|
| 1 dic 2026 | Encuesta en página web propia que envía a Google Sheets (no KoboToolbox, como decía el documento de preguntas). | Permite leer el CSV de Exportify en el celular de la persona y quedarse solo con las 50 canciones más recientes. |
| 8 dic 2026 | La población pasa de "UNAL y UdeA" a "estudiantes de cualquier institución de educación superior de Medellín y el Valle de Aburrá". La pregunta de universidad pasa de 2 opciones a una lista de 30 instituciones más "Otra". | Varios encuestados eran de otras universidades. Las preguntas de investigación no cambian. Las respuestas anteriores al cambio solo podían marcar UNAL o UdeA (ver G08-P06 en limitaciones). |
| 8–11 dic 2026 | El enlace de cada encuestador queda con su nombre (antes "Integrante 2" e "Integrante 3"). | Algunos encuestados no sabían qué opción marcar. |
| 11 dic 2026 | El campo de promedio acepta coma decimal (3,8). | En varios celulares no dejaba escribir decimales; algunas personas redondearon su promedio antes de esa fecha. |

## Decisiones de limpieza (en `R/00_configuracion.R` y `R/01_leer_encuesta.R`)

1. **Excluidas (5 de 38 envíos):** G08-P01 y G08-P02 (pruebas de un integrante), G08-P04 (duplicado exacto de G08-P03), G08-P26 (no es estudiante de educación superior), G08-P33 (carrera inventada; la persona lo reconoció). Quedan **33 personas**: 10 de la UNAL (el máximo permitido).
2. **G08-P14 tiene 100 filas de canciones**: alguien borró una fila de la pestaña `personas` y el script de la encuesta repitió el código. Se conservan las 50 canciones del envío de P14 (segundo bloque).
3. **Encuestador:** "Integrante 2" = Joseph Tomas López Ramírez; "Integrante 3" = Valeria Mariam Pérez Gil (enlaces que se repartieron antes del 8 de diciembre).
4. **Nivel educativo:** la pregunta decía "terminado o en curso". Las personas matriculadas en una universidad que marcaron "Secundaria" o "Técnico" se recodifican como "Universitario" (11 casos). En el SENA se deja lo que marcaron.
5. **Área de la carrera:** una persona de Economía marcó "Ciencias sociales"; se unifica con las demás de Economía.
6. **Datos raros que se conservan:** G08-P17 (ocupación "Pensionado" con 18 años) y las horas de estudio de G08-P21 y G08-P24 (atípicas por la regla de 1,5 RIC). Se conservan porque no hay forma de saber si son errores; el análisis usa medidas robustas (mediana, Spearman).
7. **Promedio:** 7 personas no lo dieron (opción permitida). Los análisis con promedio usan solo quienes lo dieron; no se imputa.

## Codificación de las métricas

- **Idioma** (`datos/codificacion/idioma.csv`): codificación del grupo para cada canción distinta. Se asignó el idioma principal del artista y luego se revisaron por título los casos en que título y artista no coincidían (por ejemplo, artistas latinos con canciones en inglés). Categorías: español, inglés, coreano, otros idiomas e instrumental. El primer borrador se hizo con ayuda de IA y fue revisado por el grupo (ver README).
- **Género** (`datos/codificacion/generos_mapa.csv`): MusicBrainz no tiene género por canción, sino etiquetas del artista escritas por usuarios. Se toma la etiqueta con más votos del artista principal que coincida con alguno de los patrones de la tabla, en el orden de la tabla, y se agrupa en 9 géneros amplios más "Otro". Si MusicBrainz no encuentra al artista con confianza (puntaje < 90) o no tiene etiquetas, el género queda faltante; no se reemplaza a mano.
- **BPM de Deezer igual a 0** se trata como faltante (Deezer usa 0 cuando no tiene el dato).
- **Diversidad:** índice de Shannon de los géneros y número de artistas distintos, promediados sobre 200 submuestras aleatorias de 30 canciones por persona (rarefacción, semilla 2026).
