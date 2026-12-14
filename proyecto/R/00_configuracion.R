# ============================================================
# 00_configuracion.R — paquetes, rutas y decisiones de limpieza
# Grupo G08 · EDAED 2026-2 · UNAL Medellín
# Todos los demás guiones empiezan con source(here::here("R", "00_configuracion.R"))
# ============================================================

suppressPackageStartupMessages({
  library(here)       # rutas relativas a la raíz del proyecto (archivo .here)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(stringr)
  library(purrr)
  library(jsonlite)
  library(ggplot2)
  library(patchwork)
  library(scales)
  library(forcats)
  library(ggrepel)
})

# ---- Rutas -------------------------------------------------
ruta_encuesta <- here("datos", "encuesta")      # CSV descargados de la hoja de Google
ruta_raw      <- here("datos", "raw")           # respuestas crudas de las API (JSON, no se editan)
ruta_codif    <- here("datos", "codificacion")  # codificación manual (idioma, géneros)
ruta_limpios  <- here("datos", "limpios")       # tablas limpias que generan los guiones
ruta_figs     <- here("resultados", "figuras")
ruta_result   <- here("resultados")
for (d in c(ruta_limpios, ruta_figs)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# ---- Decisiones de limpieza (ver bitacora/bitacora.md) ------
# Filas de la hoja que NO entran al análisis y por qué.
excluidas <- tribble(
  ~codigo,    ~motivo,
  "G08-P01",  "Prueba de un integrante del grupo (Santiago); los integrantes no cuentan",
  "G08-P02",  "Prueba de un integrante del grupo (Santiago); los integrantes no cuentan",
  "G08-P04",  "Duplicado exacto de G08-P03 (mismas respuestas y mismas 50 canciones)",
  "G08-P26",  "No es estudiante de educación superior (colegio; carrera 'Ninguna')",
  "G08-P33",  "Respuesta no confiable: carrera inventada; la persona lo reconoció"
)

# G08-P14 tiene 100 filas en 'canciones': alguien borró una fila de 'personas' y el
# script repitió el código. Se conservan las 50 filas del envío de P14 (las del
# segundo bloque, con canciones añadidas hasta el 2026-12-10).
p14_bloque <- 2

# Enlaces viejos de la encuesta: 'Integrante 2' = Joseph, 'Integrante 3' = Valeria.
recodificar_encuestador <- c(
  "Integrante 2" = "Joseph Tomas López Ramírez",
  "Integrante 3" = "Valeria Mariam Pérez Gil"
)

n_rarefaccion <- 30   # las medidas de diversidad se calculan con 30 canciones
semilla       <- 2026 # para la rarefacción y el clúster

# ---- Estilo de las gráficas ------------------------------
# Paleta reducida con los colores característicos de Spotify: verdes, lima, negro,
# grises y blanco. Las figuras van sobre fondo oscuro para integrarse con el póster.
sp <- c(verde = "#1DB954", verde_claro = "#1ED760", lima = "#CDF564", menta = "#A7E8BD",
        negro = "#121212", tarjeta = "#181818", gris_oscuro = "#535353", gris = "#B3B3B3",
        blanco = "#FFFFFF")
paleta_sp <- c(unname(sp[c("verde", "lima")]), "#191414", unname(sp[c("menta", "gris", "gris_oscuro")]))
tema_g08 <- theme_minimal(base_size = 13) +
  theme(plot.background = element_rect(fill = "white", colour = NA),
        panel.background = element_rect(fill = "white", colour = NA),
        text = element_text(colour = "#191414"),
        axis.text = element_text(colour = sp[["gris_oscuro"]]),
        strip.text = element_text(colour = "#191414", face = "bold"),
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(colour = sp[["gris_oscuro"]]),
        plot.caption = element_text(colour = sp[["gris_oscuro"]], size = 9, hjust = 0),
        panel.grid.major = element_line(colour = "#ECECEC"),
        panel.grid.minor = element_blank(),
        legend.position = "bottom",
        plot.margin = margin(10, 12, 8, 10))
theme_set(tema_g08)
# Puntos con borde negro para que el lima se vea sobre blanco
update_geom_defaults("point", list(shape = 21, colour = "#191414", fill = sp[["verde"]], stroke = .4))
update_geom_defaults("text", list(colour = "#191414"))
update_geom_defaults("text_repel", list(colour = "#191414"))
coma <- label_number(decimal.mark = ",", big.mark = ".", accuracy = 0.01)
pct  <- label_percent(decimal.mark = ",", accuracy = 1)
col_verde <- sp[["verde"]]; col_oscuro <- sp[["negro"]]
