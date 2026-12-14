# ============================================================
# 04_tabla_personas.R — agrega las canciones por persona y une con la encuesta
# Sin internet. Salida: datos/limpios/personas.csv (una fila por persona)
#                        resultados/icc_spearman_brown.csv
#                        resultados/medias_30_vs_50.csv
# ============================================================
source(here::here("R", "00_configuracion.R"))

metricas <- read_csv(file.path(ruta_limpios, "canciones_metricas.csv"), show_col_types = FALSE)
encuesta <- read_csv(file.path(ruta_limpios, "encuesta_personas.csv"), show_col_types = FALSE)
rasgos <- c("acousticness", "danceability", "energy", "instrumentalness", "liveness",
            "loudness", "speechiness", "tempo", "valence")
anio_extraccion <- 2026

# ---- 1. Resumen de cada rasgo de audio por persona -------------------------------
resumen_rasgos <- metricas |>
  group_by(codigo) |>
  summarise(n_con_rasgos = sum(!is.na(energy)),
            across(all_of(rasgos),
                   list(media = ~ mean(.x, na.rm = TRUE), mediana = ~ median(.x, na.rm = TRUE),
                        de = ~ sd(.x, na.rm = TRUE), riq = ~ IQR(.x, na.rm = TRUE)),
                   .names = "{.col}_{.fn}"),
            .groups = "drop") |>
  mutate(across(where(is.numeric), ~ if_else(is.nan(.x), NA_real_, .x)))
# Si una persona tiene menos de 10 canciones con rasgos, sus resúmenes no son confiables
resumen_rasgos <- resumen_rasgos |>
  mutate(across(matches(paste0("^(", paste(rasgos, collapse = "|"), ")_")),
                ~ if_else(n_con_rasgos < 10, NA_real_, .x)))

# ---- 2. Otras medidas por persona --------------------------------------------------
otras <- metricas |>
  group_by(codigo) |>
  summarise(n_canciones = n(),
            popularidad_media = mean(deezer_rank, na.rm = TRUE),
            antiguedad_media = mean(anio_extraccion - anio_lanzamiento, na.rm = TRUE),
            antiguedad_mediana = median(anio_extraccion - anio_lanzamiento, na.rm = TRUE),
            prop_explicitas = mean(explicita, na.rm = TRUE),
            prop_espanol = mean(idioma == "español", na.rm = TRUE),
            prop_ingles = mean(idioma == "inglés", na.rm = TRUE),
            prop_otro_idioma = mean(!idioma %in% c("español", "inglés"), na.rm = TRUE),
            bpm_medio = mean(bpm, na.rm = TRUE),
            .groups = "drop") |>
  mutate(across(where(is.numeric), ~ if_else(is.nan(.x), NA_real_, .x)))

# Proporción de cada género en la lista (pregunta 1)
generos <- metricas |>
  filter(!is.na(genero)) |>
  count(codigo, genero) |>
  group_by(codigo) |> mutate(prop = n / sum(n)) |> ungroup() |>
  select(-n) |>
  mutate(genero = paste0("gen_", str_replace_all(str_to_lower(genero), "[^a-z]+", "_"))) |>
  pivot_wider(names_from = genero, values_from = prop, values_fill = 0)

# ---- 3. Diversidad con rarefacción a 30 canciones --------------------------------
# Para cada persona se toman 200 submuestras aleatorias de 30 canciones (sin reemplazo)
# y se promedia. Así las listas de 50 (Spotify) y de 30 (declaradas) son comparables.
shannon <- function(x) { x <- x[!is.na(x)]; if (!length(x)) return(NA_real_)
  p <- table(x) / length(x); -sum(p * log(p)) }
set.seed(semilla)
diversidad <- metricas |>
  group_by(codigo) |>
  group_modify(function(d, ...) {
    reps <- replicate(200, {
      s <- d[sample(nrow(d), min(n_rarefaccion, nrow(d))), ]
      c(shannon(s$genero), n_distinct(s$artista_principal))
    })
    tibble(shannon_generos = mean(reps[1, ], na.rm = TRUE),
           artistas_distintos = mean(reps[2, ]),
           n_generos_distintos = n_distinct(na.omit(d$genero)))
  }) |>
  ungroup()

personas <- encuesta |>
  left_join(resumen_rasgos, by = "codigo") |>
  left_join(otras, by = c("codigo", "n_canciones")) |>
  left_join(generos, by = "codigo") |>
  left_join(diversidad, by = "codigo")
stopifnot(nrow(personas) == nrow(encuesta))
write_csv(personas, file.path(ruta_limpios, "personas.csv"))

# ---- 4. Variabilidad intrapersonal: ICC(1) y Spearman-Brown -----------------------
# ICC(1) de un ANOVA de una vía (persona como factor aleatorio), con grupos de tamaño
# distinto (k0 = tamaño "efectivo" de grupo).
icc1 <- function(y, g) {
  ok <- !is.na(y); y <- y[ok]; g <- factor(g[ok])
  a <- anova(lm(y ~ g)); msb <- a[1, "Mean Sq"]; msw <- a[2, "Mean Sq"]
  n_i <- table(g); N <- sum(n_i); k <- length(n_i)
  k0 <- (N - sum(n_i^2) / N) / (k - 1)
  (msb - msw) / (msb + (k0 - 1) * msw)
}
spearman_brown <- function(r, k) k * r / (1 + (k - 1) * r)
de_intra <- function(r) {                 # desviación estándar media dentro de cada persona
  s <- tapply(metricas[[r]], metricas$codigo, sd, na.rm = TRUE)
  mean(s, na.rm = TRUE)
}
icc <- tibble(rasgo = rasgos,
              icc = map_dbl(rasgos, \(r) icc1(metricas[[r]], metricas$codigo)),
              de_intra = map_dbl(rasgos, de_intra),
              de_entre_medias = map_dbl(rasgos, \(r) sd(personas[[paste0(r, "_media")]], na.rm = TRUE))) |>
  mutate(fiabilidad_30 = spearman_brown(icc, 30),
         fiabilidad_50 = spearman_brown(icc, 50))
write_csv(icc, file.path(ruta_result, "icc_spearman_brown.csv"))

# ---- 5. Listas de Spotify: medias con las primeras 30 vs. con las 50 ---------------
medias_30_50 <- metricas |>
  filter(origen_lista == "spotify") |>
  group_by(codigo) |> filter(n() == 50) |>
  summarise(across(all_of(rasgos),
                   list(m30 = ~ mean(.x[posicion <= 30], na.rm = TRUE),
                        m50 = ~ mean(.x, na.rm = TRUE))), .groups = "drop") |>
  pivot_longer(-codigo, names_to = c("rasgo", "n"), names_sep = "_m") |>
  pivot_wider(names_from = n, values_from = value, names_prefix = "media_") |>
  group_by(rasgo) |>
  summarise(personas = n(),
            correlacion_30_50 = cor(media_30, media_50, use = "complete.obs"),
            dif_media_abs = mean(abs(media_30 - media_50), na.rm = TRUE), .groups = "drop")
write_csv(medias_30_50, file.path(ruta_result, "medias_30_vs_50.csv"))
message("Tabla personas: ", nrow(personas), " filas y ", ncol(personas), " columnas")
