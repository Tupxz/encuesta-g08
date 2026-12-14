# ============================================================
# 05_analisis.R — calidad de datos, descripción, relaciones y multivariado
# Sin internet. Lee datos/limpios/ y resultados/ ; escribe figuras y cifras.
# Todas las cifras que usa el póster quedan en resultados/cifras.csv
# ============================================================
source(here::here("R", "00_configuracion.R"))

metricas <- read_csv(file.path(ruta_limpios, "canciones_metricas.csv"), show_col_types = FALSE)
personas <- read_csv(file.path(ruta_limpios, "personas.csv"), show_col_types = FALSE) |>
  mutate(horas_estudio_grupo = factor(horas_estudio_grupo, levels = c("0–6 h", "7–15 h", "16 h o más")),
         trabaja = factor(trabaja, levels = c("No", "Sí")),
         origen_lista = factor(origen_lista, levels = c("spotify", "declarada"),
                               labels = c("Spotify", "Declarada")))
icc <- read_csv(file.path(ruta_result, "icc_spearman_brown.csv"), show_col_types = FALSE)
completitud <- read_csv(file.path(ruta_result, "completitud_fuentes.csv"), show_col_types = FALSE)

rasgos <- c("acousticness", "danceability", "energy", "instrumentalness", "liveness",
            "loudness", "speechiness", "tempo", "valence")
nombres_rasgos <- c(acousticness = "Acústica", danceability = "Bailabilidad", energy = "Energía",
                    instrumentalness = "Instrumentalidad", liveness = "En vivo", loudness = "Volumen (dB)",
                    speechiness = "Voz hablada", tempo = "Tempo (BPM)", valence = "Valencia")
fuente_rb <- "Rasgos de audio: ReccoBeats (no son los valores de Spotify)."
cifras <- list()                         # aquí se van guardando los números del póster
guardar <- function(p, nombre, ancho = 9, alto = 6) {
  ggsave(file.path(ruta_figs, paste0(nombre, ".png")), p, width = ancho, height = alto, dpi = 200, bg = "white")
}
spearman <- function(x, y) {             # rho de Spearman, n y valor p (solo descriptivo)
  ok <- complete.cases(x, y)
  if (sum(ok) < 5) return(tibble(rho = NA_real_, n = sum(ok), p = NA_real_))
  t <- suppressWarnings(cor.test(x[ok], y[ok], method = "spearman", exact = FALSE))
  tibble(rho = unname(t$estimate), n = sum(ok), p = t$p.value)
}

# ============================================================
# 1. CALIDAD DE LOS DATOS
# ============================================================
cifras$n_personas  <- nrow(personas)
cifras$n_canciones <- nrow(metricas)
cifras$n_spotify   <- sum(personas$origen_lista == "Spotify")
cifras$n_declarada <- sum(personas$origen_lista == "Declarada")
cifras$n_unal      <- sum(personas$universidad_corta == "UNAL")
cifras$pct_rasgos  <- completitud$ReccoBeats_rasgos[completitud$origen_lista == "total"]
cifras$pct_rasgos_spotify <- completitud$ReccoBeats_rasgos[completitud$origen_lista == "spotify"]
cifras$pct_deezer  <- completitud$Deezer_ficha[completitud$origen_lista == "total"]
cifras$pct_genero  <- completitud$MusicBrainz_genero[completitud$origen_lista == "total"]
cifras$n_sin_promedio <- sum(is.na(personas$promedio))

# Canciones repetidas entre personas (misma canción en dos o más listas)
repetidas <- metricas |>
  mutate(clave = coalesce(isrc, str_to_lower(paste(titulo, artista_principal)))) |>
  distinct(codigo, clave, titulo, artista_principal) |>
  count(clave, titulo, artista_principal, name = "personas") |>
  filter(personas > 1) |> arrange(desc(personas))
write_csv(repetidas, file.path(ruta_result, "canciones_repetidas.csv"))
cifras$n_canciones_repetidas <- nrow(repetidas)
# Misma canción dos veces en una lista (mismo ISRC con distinto ID de Spotify)
cifras$n_duplicados_internos <- metricas |> filter(!is.na(isrc)) |> count(codigo, isrc) |> filter(n > 1) |> nrow()

# Atípicos en variables de la encuesta (regla de 1,5 RIC)
atipico <- function(x) { q <- quantile(x, c(.25, .75), na.rm = TRUE); x > q[2] + 1.5 * diff(q) | x < q[1] - 1.5 * diff(q) }
atipicos <- personas |>
  transmute(codigo, horas_estudio, at_horas = atipico(horas_estudio),
            promedio, at_promedio = atipico(promedio)) |>
  filter(at_horas | at_promedio)
write_csv(atipicos, file.path(ruta_result, "atipicos_encuesta.csv"))
cifras$atipicos_horas <- paste(atipicos$codigo[atipicos$at_horas], collapse = ", ")

# ============================================================
# 2. DESCRIPCIÓN UNIVARIADA
# ============================================================
# 2a. Rasgos de audio a nivel canción: densidad + caja
largo <- metricas |> select(codigo, all_of(rasgos)) |>
  pivot_longer(-codigo, names_to = "rasgo", values_to = "valor") |>
  filter(!is.na(valor)) |>
  mutate(rasgo = nombres_rasgos[rasgo])
p_u1 <- ggplot(largo, aes(valor)) +
  geom_histogram(bins = 30, fill = sp[["verde"]], colour = "white") +
  facet_wrap(~ rasgo, scales = "free") +
  labs(title = "Distribución de los rasgos de audio (nivel canción)",
       subtitle = "Instrumentalidad y voz hablada son muy asimétricas: la mayoría de canciones tiene letra",
       x = NULL, y = "Canciones", caption = fuente_rb)
guardar(p_u1, "u1_rasgos_histogramas", 11, 8)

resumen_rasgos_canc <- largo |> group_by(rasgo) |>
  summarise(n = n(), media = mean(valor), mediana = median(valor), de = sd(valor),
            riq = IQR(valor), asimetria = mean((valor - mean(valor))^3) / sd(valor)^3)
write_csv(resumen_rasgos_canc, file.path(ruta_result, "resumen_rasgos_canciones.csv"))

# 2b. Variables de la encuesta: barras
socio <- c("sexo", "estrato", "ingreso_hogar", "nivel_educativo_padres", "universidad_corta",
           "area_carrera", "trabaja", "cuenta_spotify", "horas_musica", "musica_al_estudiar")
frec <- map_dfr(socio, \(v) personas |> count(valor = as.character(.data[[v]])) |>
                  mutate(variable = v, prop = n / sum(n)))
write_csv(frec, file.path(ruta_result, "frecuencias_encuesta.csv"))
p_u2 <- frec |>
  mutate(valor = coalesce(valor, "Sin dato"), variable = str_replace_all(variable, "_", " ")) |>
  ggplot(aes(n, fct_reorder(valor, n))) +
  geom_col(fill = sp[["verde"]]) +
  facet_wrap(~ variable, scales = "free", ncol = 2) +
  labs(title = "Quiénes respondieron", x = "Personas", y = NULL)
guardar(p_u2, "u2_encuesta_barras", 11, 14)

resumen_num <- personas |>
  summarise(across(c(edad, semestre, horas_estudio, promedio),
                   list(n = ~ sum(!is.na(.x)), media = ~ mean(.x, na.rm = TRUE), mediana = ~ median(.x, na.rm = TRUE),
                        de = ~ sd(.x, na.rm = TRUE), riq = ~ IQR(.x, na.rm = TRUE),
                        min = ~ min(.x, na.rm = TRUE), max = ~ max(.x, na.rm = TRUE)))) |>
  pivot_longer(everything(), names_to = c("variable", "medida"), names_pattern = "(.*)_(n|media|mediana|de|riq|min|max)$")
write_csv(resumen_num, file.path(ruta_result, "resumen_numericas_encuesta.csv"))
cifras$horas_mediana <- median(personas$horas_estudio)
cifras$promedio_mediana <- median(personas$promedio, na.rm = TRUE)

# ============================================================
# 3. VARIABILIDAD DENTRO DE CADA PERSONA (ICC y Spearman-Brown)
# ============================================================
p6 <- icc |>
  mutate(rasgo = nombres_rasgos[rasgo], icc = pmax(icc, 0)) |>
  select(rasgo, `ICC (1 canción)` = icc, `Media de 30 canciones` = fiabilidad_30,
         `Media de 50 canciones` = fiabilidad_50) |>
  mutate(across(-rasgo, ~ pmax(.x, 0))) |>
  pivot_longer(-rasgo, names_to = "medida", values_to = "valor") |>
  mutate(medida = factor(medida, levels = c("ICC (1 canción)", "Media de 30 canciones", "Media de 50 canciones")),
         rasgo = fct_reorder(rasgo, valor, .fun = max)) |>
  ggplot(aes(valor, rasgo, fill = medida)) +
  geom_col(position = position_dodge(width = .8), width = .75) +
  geom_vline(xintercept = .7, linetype = 2, colour = sp[["gris"]]) +
  scale_fill_manual(values = c(sp[["gris"]], sp[["lima"]], sp[["verde"]])) +
  scale_x_continuous(labels = coma, limits = c(0, 1)) +
  labs(title = NULL,
       subtitle = "ICC: variación de una canción que se debe a la persona\nSpearman-Brown: fiabilidad de la media de la lista",
       x = NULL, y = NULL, fill = NULL, caption = paste(fuente_rb, "Línea: fiabilidad 0,7."))
guardar(p6, "f6_icc_fiabilidad", 7, 4.6)
icc_ord <- icc |> arrange(desc(icc))
cifras$icc_max_rasgo <- nombres_rasgos[icc_ord$rasgo[1]]; cifras$icc_max <- icc_ord$icc[1]
cifras$icc_min_rasgo <- nombres_rasgos[last(icc_ord$rasgo)]; cifras$icc_min <- last(icc_ord$icc)
cifras$fiab30_energia <- icc$fiabilidad_30[icc$rasgo == "energy"]
medias_30_50 <- read_csv(file.path(ruta_result, "medias_30_vs_50.csv"), show_col_types = FALSE)
cifras$cor_30_50_min <- min(medias_30_50$correlacion_30_50, na.rm = TRUE)

# ============================================================
# 4. PREGUNTA 1: géneros según horas de estudio
# ============================================================
cols_gen <- grep("^gen_", names(personas), value = TRUE)
# Nombre legible de cada columna gen_* (misma regla que en 04_tabla_personas.R)
mapa_gen <- read_csv(file.path(ruta_codif, "generos_mapa.csv"), show_col_types = FALSE) |>
  distinct(genero) |> add_row(genero = "Otro") |>
  mutate(col = paste0("gen_", str_replace_all(str_to_lower(genero), "[^a-z]+", "_")))
etiqueta_gen <- function(x) mapa_gen$genero[match(x, mapa_gen$col)]
mezcla <- personas |>
  select(codigo, horas_estudio_grupo, all_of(cols_gen)) |>
  pivot_longer(all_of(cols_gen), names_to = "genero", values_to = "prop") |>
  filter(!is.na(prop)) |>                      # personas sin ningún género identificado
  group_by(horas_estudio_grupo, genero) |>
  summarise(prop = mean(prop), n = n(), .groups = "drop") |>
  mutate(genero = etiqueta_gen(genero),
         grupo = fct_reorder(paste0(horas_estudio_grupo, "\n(n = ", n, ")"), as.integer(horas_estudio_grupo)))
write_csv(mezcla, file.path(ruta_result, "p1_mezcla_generos_horas.csv"))
# Para la figura: los 5 géneros con más peso en toda la muestra y el resto en "Otros géneros"
top_gen <- mezcla |> group_by(genero) |> summarise(p = mean(prop)) |> slice_max(p, n = 5) |> pull(genero)
mezcla_fig <- mezcla |>
  mutate(genero = if_else(genero %in% top_gen, genero, "Otros géneros")) |>
  group_by(grupo, genero) |> summarise(prop = sum(prop), .groups = "drop") |>
  mutate(genero = factor(genero, levels = rev(c(top_gen, "Otros géneros"))))
p1 <- ggplot(mezcla_fig, aes(grupo, prop, fill = genero)) +
  geom_col(width = .7, colour = "white", linewidth = .6) +
  scale_y_continuous(labels = pct) +
  scale_fill_manual(values = setNames(paleta_sp, c(top_gen, "Otros géneros"))) +
  labs(title = NULL,
       subtitle = "Proporción media de cada género en la lista de cada persona",
       x = "Horas de estudio a la semana (fuera de clase)", y = NULL, fill = NULL,
       caption = "Género: etiqueta principal del artista en MusicBrainz, agrupada por el grupo G08.") +
  guides(fill = guide_legend(nrow = 2, reverse = TRUE))
guardar(p1, "f1_generos_horas", 7, 6.2)

# rho de Spearman entre horas de estudio y la proporción de cada género
p1_rho <- map_dfr(cols_gen, \(g) spearman(personas$horas_estudio, personas[[g]]) |>
                    mutate(genero = etiqueta_gen(g))) |> arrange(desc(abs(rho)))
write_csv(p1_rho, file.path(ruta_result, "p1_spearman_horas_generos.csv"))
cifras$p1_genero_top <- p1_rho$genero[1]; cifras$p1_rho_top <- p1_rho$rho[1]

# ============================================================
# 5. PREGUNTA 2 (y 4): promedio vs. instrumentalidad, voz hablada y energía
# ============================================================
p2_datos <- personas |>
  filter(!is.na(promedio)) |>
  select(codigo, promedio, trabaja, instrumentalness_media, speechiness_media, energy_media) |>
  pivot_longer(ends_with("_media"), names_to = "rasgo", values_to = "valor") |>
  mutate(rasgo = nombres_rasgos[str_remove(rasgo, "_media")])
p2_rho <- p2_datos |> group_by(rasgo) |>
  group_modify(\(d, ...) bind_rows(spearman(d$promedio, d$valor) |> mutate(grupo = "Todos"),
                                   spearman(d$promedio[d$trabaja == "No"], d$valor[d$trabaja == "No"]) |> mutate(grupo = "Solo estudia"),
                                   spearman(d$promedio[d$trabaja == "Sí"], d$valor[d$trabaja == "Sí"]) |> mutate(grupo = "Trabaja"))) |>
  ungroup()
write_csv(p2_rho, file.path(ruta_result, "p2_p4_spearman_promedio_rasgos.csv"))
etiq_rho <- p2_rho |> filter(grupo == "Todos") |>
  mutate(txt = paste0(rasgo, "\nrho = ", coma(rho), " (n = ", n, ")"))
p2_datos <- p2_datos |> left_join(select(etiq_rho, rasgo, txt), by = "rasgo")
p2 <- ggplot(p2_datos, aes(valor, promedio)) +
  geom_smooth(method = "loess", formula = y ~ x, se = FALSE, colour = sp[["gris"]], linewidth = .7, span = 1) +
  geom_point(aes(fill = trabaja), size = 3) +
  facet_wrap(~ txt, scales = "free_x") +
  scale_fill_manual(values = c("No" = sp[["verde"]], "Sí" = sp[["lima"]]), labels = c("Solo estudia", "Trabaja")) +
  scale_x_continuous(labels = coma) + scale_y_continuous(labels = coma) +
  labs(title = NULL,
       subtitle = "Una persona por punto (media de su lista); curva LOESS; rho de Spearman",
       x = "Media de la lista", y = "Promedio acumulado (0–5)", fill = NULL, caption = fuente_rb)
guardar(p2, "f2_promedio_rasgos", 8, 5)

# ============================================================
# 6. PREGUNTA 3: diversidad de géneros (Shannon) vs. promedio, por área
# ============================================================
personas <- personas |>
  mutate(area_corta = case_when(
    str_detect(area_carrera, "Economía") ~ "Economía y administración",
    str_detect(area_carrera, "Ingeniería") ~ "Ingeniería y arquitectura",
    str_detect(area_carrera, "exactas") ~ "Ciencias exactas",
    TRUE ~ "Otras áreas"))
p3_rho <- bind_rows(spearman(personas$shannon_generos, personas$promedio) |> mutate(area = "Todas"),
                    personas |> group_by(area = area_corta) |>
                      group_modify(\(d, ...) spearman(d$shannon_generos, d$promedio)) |> ungroup())
write_csv(p3_rho, file.path(ruta_result, "p3_spearman_shannon_promedio.csv"))
p3 <- personas |> filter(!is.na(promedio)) |>
  ggplot(aes(shannon_generos, promedio, fill = area_corta)) +
  geom_point(size = 3.4) +
  geom_smooth(aes(group = 1), method = "lm", formula = y ~ x, se = FALSE, colour = sp[["gris"]], linetype = 2, show.legend = FALSE) +
  geom_text_repel(aes(label = str_remove(codigo, "G08-")), size = 3, colour = "#191414", show.legend = FALSE, seed = semilla) +
  scale_fill_manual(values = c(sp[["verde"]], sp[["lima"]], "#191414", sp[["gris"]])) +
  guides(fill = guide_legend(nrow = 2)) +
  scale_x_continuous(labels = coma) + scale_y_continuous(labels = coma) +
  labs(title = NULL,
       subtitle = paste0("Índice de Shannon con 30 canciones (rarefacción); rho = ",
                         coma(p3_rho$rho[1]), ", n = ", p3_rho$n[1]),
       x = "Diversidad de géneros (Shannon, nats)", y = "Promedio acumulado (0–5)", fill = NULL,
       caption = "Géneros: MusicBrainz. Línea: tendencia lineal, solo como guía visual.")
guardar(p3, "f3_shannon_promedio", 7, 5.6)

# ============================================================
# 7. EXPLORACIÓN MULTIVARIADA: componentes principales de las personas
# ============================================================
pca_datos <- personas |> select(codigo, horas_estudio_grupo, promedio, paste0(rasgos, "_media")) |>
  drop_na(ends_with("_media"))
pca <- prcomp(select(pca_datos, ends_with("_media")), scale. = TRUE)
var_exp <- summary(pca)$importance[2, 1:2]
cifras$pca_var_pc1 <- var_exp[1]; cifras$pca_var_pc2 <- var_exp[2]
cargas <- as_tibble(pca$rotation[, 1:2], rownames = "rasgo") |>
  mutate(rasgo = nombres_rasgos[str_remove(rasgo, "_media")])
write_csv(cargas, file.path(ruta_result, "pca_cargas.csv"))
puntos <- bind_cols(pca_datos, as_tibble(pca$x[, 1:2]))
esc <- max(abs(puntos$PC1), abs(puntos$PC2)) / max(abs(cargas$PC1), abs(cargas$PC2)) * .8
p4 <- ggplot(puntos, aes(PC1, PC2)) +
  geom_hline(yintercept = 0, colour = "#D9D9D9") + geom_vline(xintercept = 0, colour = "#D9D9D9") +
  geom_segment(data = cargas, aes(0, 0, xend = PC1 * esc, yend = PC2 * esc),
               arrow = arrow(length = unit(.2, "cm")), colour = sp[["gris"]]) +
  geom_text(data = cargas, aes(PC1 * esc * 1.12, PC2 * esc * 1.12, label = rasgo), colour = sp[["gris_oscuro"]], size = 3.3) +
  geom_point(aes(fill = horas_estudio_grupo), size = 3.2) +
  geom_text_repel(aes(label = str_remove(codigo, "G08-")), size = 2.8, colour = "#191414", seed = semilla) +
  scale_fill_manual(values = c("white", sp[["lima"]], sp[["verde"]])) +
  labs(title = NULL,
       subtitle = paste0("Una persona por punto · CP1 explica ", pct(var_exp[1]), " y CP2 ", pct(var_exp[2])),
       x = "CP1", y = "CP2", fill = "Horas de estudio", caption = fuente_rb)
guardar(p4, "f4_pca", 7, 5.2)

# ============================================================
# 8. SPOTIFY vs. DECLARADA
# ============================================================
comp <- personas |>
  select(codigo, origen_lista, `Antigüedad media (años)` = antiguedad_media,
         `Popularidad en Deezer (rank)` = popularidad_media, `Proporción en español` = prop_espanol,
         `Artistas distintos (de 30)` = artistas_distintos) |>
  pivot_longer(-c(codigo, origen_lista), names_to = "medida", values_to = "valor")
comp_resumen <- comp |> group_by(medida, origen_lista) |>
  summarise(n = sum(!is.na(valor)), mediana = median(valor, na.rm = TRUE), .groups = "drop")
write_csv(comp_resumen, file.path(ruta_result, "spotify_vs_declarada.csv"))
p5 <- ggplot(comp, aes(origen_lista, valor, fill = origen_lista)) +
  geom_boxplot(width = .55, outlier.shape = NA, colour = "#191414") +
  geom_jitter(width = .12, size = 1.8, fill = "white") +
  facet_wrap(~ medida, scales = "free_y", ncol = 2) +
  scale_fill_manual(values = unname(sp[c("verde", "lima")]), guide = "none") +
  scale_y_continuous(labels = label_number(decimal.mark = ",", big.mark = ".")) +
  labs(title = NULL,
       subtitle = "Cada punto es una persona",
       x = NULL, y = NULL, caption = "Antigüedad y popularidad: Deezer. Idioma: codificación del grupo.")
guardar(p5, "f5_spotify_vs_declarada", 7, 5.1)
med <- function(m, o) comp_resumen$mediana[comp_resumen$medida == m & str_starts(comp_resumen$origen_lista, o)]
cifras$antig_spotify <- med("Antigüedad media (años)", "Spotify")
cifras$antig_declarada <- med("Antigüedad media (años)", "Declarada")

# ---- Cifras adicionales para el texto del póster ----
r_ <- function(tab, ...) filter(tab, ...)
cifras$p1_rho_instr <- r_(p1_rho, genero == "Instrumental clásica y jazz")$rho
cifras$p1_p_instr   <- r_(p1_rho, genero == "Instrumental clásica y jazz")$p
cifras$p1_rho_rap   <- r_(p1_rho, genero == "Rap y trap")$rho
cifras$p1_reg_16    <- r_(mezcla, horas_estudio_grupo == "16 h o más", genero == "Reguetón y urbano latino")$prop
cifras$p1_pop_16    <- r_(mezcla, horas_estudio_grupo == "16 h o más", genero == "Pop")$prop
cifras$p1_pop_0_6   <- r_(mezcla, horas_estudio_grupo == "0–6 h", genero == "Pop")$prop
cifras$p2_rho_instr <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Todos")$rho
cifras$p2_n         <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Todos")$n
cifras$p2_p_instr   <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Todos")$p
cifras$p2_rho_energia <- r_(p2_rho, rasgo == "Energía", grupo == "Todos")$rho
cifras$p2_rho_voz   <- r_(p2_rho, rasgo == "Voz hablada", grupo == "Todos")$rho
cifras$p4_rho_instr_estudia <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Solo estudia")$rho
cifras$p4_n_estudia <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Solo estudia")$n
cifras$p4_n_trabaja <- r_(p2_rho, rasgo == "Instrumentalidad", grupo == "Trabaja")$n
cifras$p4_n_trabaja_total <- sum(personas$trabaja == "Sí")
cifras$p3_rho <- p3_rho$rho[1]; cifras$p3_n <- p3_rho$n[1]; cifras$p3_p <- p3_rho$p[1]
cifras$p3_rho_econ <- r_(p3_rho, area == "Economía y administración")$rho
cifras$p3_n_econ   <- r_(p3_rho, area == "Economía y administración")$n
cifras$pop_spotify   <- med("Popularidad en Deezer (rank)", "Spotify")
cifras$pop_declarada <- med("Popularidad en Deezer (rank)", "Declarada")
cifras$n_personas_rasgos <- sum(!is.na(personas$energy_media))
cifras$n_economia <- sum(personas$area_corta == "Economía y administración")
cifras$fiab30_instr <- icc$fiabilidad_30[icc$rasgo == "instrumentalness"]
cifras$fiab30_tempo <- icc$fiabilidad_30[icc$rasgo == "tempo"]
cifras$n_fiab30_07  <- sum(icc$fiabilidad_30 >= .7)
cifras$n_estrato_3_5 <- sum(personas$estrato %in% 3:5)
cifras$edad_min <- min(personas$edad); cifras$edad_max <- max(personas$edad)
# Caso que se sale: la persona con más horas de estudio
caso <- personas |> slice_max(horas_estudio, n = 1)
cifras$caso_codigo <- caso$codigo; cifras$caso_horas <- caso$horas_estudio
cifras$caso_antig <- caso$antiguedad_media
cifras$caso_rank_shannon <- rank(-personas$shannon_generos, na.last = "keep")[personas$codigo == caso$codigo]
cifras$antig_mediana_todos <- median(personas$antiguedad_media, na.rm = TRUE)
cifras$pct_espanol_canciones <- mean(metricas$idioma == "español", na.rm = TRUE)

# ============================================================
# 9. Exportar cifras
# ============================================================
tibble(cifra = names(cifras), valor = map_chr(cifras, \(x) as.character(x))) |>
  write_csv(file.path(ruta_result, "cifras.csv"))
write_csv(personas |> select(codigo, area_corta), file.path(ruta_limpios, "area_corta.csv"))
message("Análisis listo: figuras en resultados/figuras/ y cifras en resultados/cifras.csv")
