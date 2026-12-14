# ============================================================
# 01_leer_encuesta.R — lee la hoja de respuestas y aplica la limpieza
# Entrada: datos/encuesta/personas_hoja.csv y canciones_hoja.csv
#          (descargadas de la hoja "Encuesta G08 — respuestas": Archivo > Descargar > CSV)
# Salida:  datos/limpios/encuesta_personas.csv (una fila por persona válida)
#          datos/limpios/canciones_lista.csv  (una fila por persona × canción)
#          bitacora/bitacora_recoleccion.csv
# ============================================================
source(here::here("R", "00_configuracion.R"))

personas_hoja  <- read_csv(file.path(ruta_encuesta, "personas_hoja.csv"),
                           col_types = cols(.default = col_character()))
canciones_hoja <- read_csv(file.path(ruta_encuesta, "canciones_hoja.csv"),
                           col_types = cols(.default = col_character()))
stopifnot(!anyDuplicated(personas_hoja$codigo))

# ---- Bitácora: todas las filas de la hoja, con su decisión -----------------
bitacora <- personas_hoja |>
  transmute(codigo,
            fecha_envio,
            encuestador = recode(encuestador, !!!recodificar_encuestador),
            via = origen_lista,
            n_canciones = as.integer(n_canciones)) |>
  left_join(excluidas, by = "codigo") |>
  mutate(incluida = is.na(motivo),
         motivo = coalesce(motivo, ""))
write_csv(bitacora, here("bitacora", "bitacora_recoleccion.csv"))

# ---- Personas válidas -------------------------------------------------------
es_publica <- c("Universidad Nacional de Colombia, sede Medellín", "Universidad de Antioquia",
                "Instituto Tecnológico Metropolitano (ITM)", "Institución Universitaria Pascual Bravo",
                "Institución Universitaria Colegio Mayor de Antioquia", "Tecnológico de Antioquia",
                "Politécnico Colombiano Jaime Isaza Cadavid", "Institución Universitaria de Envigado (IUE)",
                "SENA")

encuesta <- personas_hoja |>
  filter(!codigo %in% excluidas$codigo) |>
  mutate(
    encuestador = recode(encuestador, !!!recodificar_encuestador),
    across(c(semestre, horas_estudio, edad, n_canciones, n_megusta_total), as.numeric),
    promedio = as.numeric(str_replace(promedio, ",", ".")),
    estrato  = suppressWarnings(as.integer(estrato)),       # "No sabe" queda NA
    carrera  = str_squish(str_to_sentence(carrera)),
    # Universitarios que marcaron Secundaria o Técnico en "nivel educativo
    # (terminado o en curso)": están en la universidad, así que su nivel es Universitario.
    # El SENA (programas técnicos y tecnológicos) se deja como lo marcaron.
    nivel_educativo_orig = nivel_educativo,
    nivel_educativo = if_else(universidad != "SENA" &
                                nivel_educativo %in% c("Secundaria (bachillerato)", "Técnico o tecnológico"),
                              "Universitario", nivel_educativo),
    # Una persona de Economía marcó "Ciencias sociales"; se unifica con el resto de Economía.
    area_carrera = if_else(str_detect(str_to_lower(carrera), "econom"),
                           "Economía, administración y contaduría", area_carrera),
    universidad_corta = case_when(
      str_detect(universidad, "Nacional") ~ "UNAL",
      universidad == "Universidad de Antioquia" ~ "UdeA",
      universidad == "Universidad EAFIT" ~ "EAFIT",
      TRUE ~ "Otras"),
    tipo_universidad = if_else(universidad %in% es_publica, "Pública", "Privada"),
    nivel_educativo_padres = factor(nivel_educativo_padres,
      levels = c("Ninguno", "Primaria", "Secundaria (bachillerato)", "Técnico o tecnológico",
                 "Universitario", "Posgrado", "No sabe")),
    ingreso_hogar = factor(ingreso_hogar,
      levels = c("Menos de 1", "Entre 1 y 2", "Entre 2 y 4", "Entre 4 y 6", "Más de 6",
                 "Prefiere no responder")),
    horas_musica = factor(horas_musica, levels = c("Menos de 1", "Entre 1 y 3", "Más de 3")),
    musica_al_estudiar = factor(musica_al_estudiar,
      levels = c("Nunca", "A veces", "Siempre o casi siempre")),
    trabaja = factor(trabaja, levels = c("No", "Sí")),
    # Grupos de horas de estudio por terciles aproximados de esta muestra
    horas_estudio_grupo = cut(horas_estudio, breaks = c(-Inf, 6, 15, Inf),
                              labels = c("0–6 h", "7–15 h", "16 h o más"))
  )

stopifnot(nrow(encuesta) == nrow(personas_hoja) - nrow(excluidas))
stopifnot(sum(encuesta$universidad_corta == "UNAL") <= 10)   # regla del enunciado

# ---- Canciones de las personas válidas --------------------------------------
canciones <- canciones_hoja |>
  filter(codigo %in% encuesta$codigo) |>
  mutate(posicion = as.integer(posicion)) |>
  group_by(codigo) |>
  mutate(bloque = cumsum(posicion == 1)) |>
  ungroup() |>
  filter(codigo != "G08-P14" | bloque == p14_bloque) |>
  select(-bloque) |>
  mutate(spotify_id = na_if(spotify_id, ""),
         isrc = na_if(isrc, ""),
         artista_principal = str_squish(str_split_i(artistas, ",", 1)),
         titulo = str_squish(titulo))

# Cada persona tiene 30 a 50 canciones, sin posiciones repetidas
control <- count(canciones, codigo)
stopifnot(all(control$n >= 30 & control$n <= 50),
          !anyDuplicated(canciones[c("codigo", "posicion")]))

write_csv(encuesta,  file.path(ruta_limpios, "encuesta_personas.csv"))
write_csv(canciones, file.path(ruta_limpios, "canciones_lista.csv"))
message("Personas válidas: ", nrow(encuesta), " · filas persona × canción: ", nrow(canciones))
