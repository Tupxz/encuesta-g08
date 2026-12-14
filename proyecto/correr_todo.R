# ============================================================
# correr_todo.R — reproduce TODO el análisis desde los JSON guardados, sin internet.
# Abra el proyecto en Positron o RStudio (la carpeta que tiene el archivo .here)
# y ejecute:  source("correr_todo.R")
# ============================================================
pasos <- c("01_leer_encuesta.R",     # limpia la encuesta y la lista de canciones
           # "02_descargar_apis.R",  # SOLO si se quieren volver a pedir los datos (usa internet)
           "03_tabla_canciones.R",   # une los JSON crudos en una tabla por canción
           "04_tabla_personas.R",    # agrega por persona, ICC y Spearman-Brown
           "05_analisis.R",          # figuras y cifras
           "06_poster.R")            # arma poster/poster.html con las cifras calculadas
for (p in pasos) {
  message("\n==== ", p, " ====")
  source(here::here("R", p), local = new.env(), encoding = "UTF-8")
}
writeLines(capture.output(sessionInfo()), here::here("resultados", "sessionInfo.txt"))
message("\nListo. Para el PDF: abra poster/poster.html en Chrome > Imprimir > Guardar como PDF ",
        "(el tamaño 90 × 120 cm ya viene definido en la página).")
