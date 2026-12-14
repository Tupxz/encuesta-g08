# ============================================================
# 03_tabla_canciones.R — une las respuestas crudas en una tabla por canción
# Funciona SIN internet: solo lee datos/raw/ y datos/codificacion/.
# Salida: datos/limpios/canciones_metricas.csv (una fila por persona × canción)
#         resultados/completitud_fuentes.csv
# ============================================================
source(here::here("R", "00_configuracion.R"))

canciones <- read_csv(file.path(ruta_limpios, "canciones_lista.csv"), show_col_types = FALSE)
nombre_seguro <- function(x) str_replace_all(x, "[^A-Za-z0-9_-]", "_")
leer <- function(f) tryCatch(fromJSON(f, simplifyVector = TRUE), error = function(e) NULL)

# ---- 1. ReccoBeats --------------------------------------------------------------
rasgos <- c("acousticness", "danceability", "energy", "instrumentalness", "liveness",
            "loudness", "speechiness", "tempo", "valence")
archivos_rb <- list.files(file.path(ruta_raw, "reccobeats"), pattern = "^lote_.*json$", full.names = TRUE)
recco <- map_dfr(archivos_rb, function(f) {
  x <- leer(f)$content
  if (is.null(x) || NROW(x) == 0) return(NULL)
  as_tibble(x) |>
    mutate(spotify_id = str_extract(href, "(?<=track/)[A-Za-z0-9]{22}")) |>
    select(spotify_id, any_of(rasgos))
}) |>
  distinct(spotify_id, .keep_all = TRUE)

# ---- 2. Deezer ----------------------------------------------------------------
campos_deezer <- function(x) {
  if (is.null(x) || !is.null(x$error) || is.null(x$id)) return(NULL)
  tibble(deezer_id = x$id, deezer_rank = x$rank,
         bpm = if (is.null(x$bpm) || x$bpm == 0) NA_real_ else x$bpm,   # 0 = sin dato
         duracion_s = x$duration, explicita = x$explicit_lyrics,
         fecha_lanzamiento = x$release_date %||% NA_character_)
}
# 2a. por ISRC
deezer_isrc <- canciones |> filter(!is.na(isrc)) |> distinct(isrc) |>
  mutate(datos = map(isrc, \(i) campos_deezer(leer(file.path(ruta_raw, "deezer",
                                                           paste0("isrc_", nombre_seguro(i), ".json")))))) |>
  unnest(datos)
# 2b. declaradas: búsqueda -> ficha completa del primer resultado
deezer_decl <- canciones |> filter(is.na(isrc)) |> distinct(titulo, artista_principal) |>
  mutate(clave = nombre_seguro(paste(titulo, artista_principal, sep = "__")),
         id = map_dbl(clave, function(k) {
           b <- leer(file.path(ruta_raw, "deezer", paste0("buscar_", k, ".json")))
           if (is.null(b) || NROW(b$data) == 0) NA_real_ else b$data$id[1]
         }),
         datos = map(id, \(i) if (is.na(i)) NULL else
           campos_deezer(leer(file.path(ruta_raw, "deezer", paste0("track_", i, ".json")))))) |>
  select(-clave, -id) |>
  unnest(datos)

# ---- 3. MusicBrainz: país y género del artista principal -------------------------
mapa <- read_csv(file.path(ruta_codif, "generos_mapa.csv"), show_col_types = FALSE) |> arrange(orden)
genero_de_etiquetas <- function(tags) {
  if (is.null(tags) || NROW(tags) == 0) return(NA_character_)
  tags <- tags[order(-tags$count), ]
  for (t in str_to_lower(tags$name)) {
    hit <- mapa$genero[str_detect(t, mapa$patron)]
    if (length(hit)) return(hit[1])
  }
  "Otro"
}
mb <- canciones |> distinct(artista_principal) |>
  mutate(datos = map(artista_principal, function(a) {
    x <- leer(file.path(ruta_raw, "musicbrainz", paste0("artista_", nombre_seguro(a), ".json")))
    if (is.null(x) || NROW(x$artists) == 0) return(NULL)
    r <- x$artists[1, ]
    if (r$score < 90) return(NULL)          # coincidencia dudosa: se deja faltante
    tibble(mb_artista = r$name,
           pais_artista = r$country %||% NA_character_,
           etiquetas = if (is.null(r$tags[[1]])) NA_character_ else paste(r$tags[[1]]$name, collapse = "; "),
           genero = genero_de_etiquetas(r$tags[[1]]))
  })) |>
  unnest(datos)

# ---- 4. Idioma (codificación del grupo) --------------------------------------------
idioma <- read_csv(file.path(ruta_codif, "idioma.csv"), show_col_types = FALSE) |>
  select(titulo, artista_principal, idioma) |>
  distinct(titulo, artista_principal, .keep_all = TRUE)

# ---- 5. Unión ---------------------------------------------------------------------
metricas <- bind_rows(
    canciones |> filter(!is.na(isrc)) |> left_join(deezer_isrc, by = "isrc", na_matches = "never"),
    canciones |> filter(is.na(isrc))  |> left_join(deezer_decl, by = c("titulo", "artista_principal"))
  ) |>
  arrange(codigo, posicion) |>
  left_join(recco, by = "spotify_id", na_matches = "never") |>
  left_join(mb, by = "artista_principal") |>
  left_join(idioma, by = c("titulo", "artista_principal")) |>
  mutate(anio_lanzamiento = as.integer(str_sub(fecha_lanzamiento, 1, 4)),
         anio_lanzamiento = if_else(anio_lanzamiento < 1900, NA_integer_, anio_lanzamiento),
         idioma = if_else(idioma == "sin dato", NA_character_, idioma))
stopifnot(nrow(metricas) == nrow(canciones))

completitud <- metricas |>
  group_by(origen_lista) |>
  summarise(n = n(),
            ReccoBeats_rasgos = mean(!is.na(energy)),
            Deezer_ficha = mean(!is.na(deezer_id)),
            Deezer_BPM = mean(!is.na(bpm)),
            Deezer_fecha = mean(!is.na(anio_lanzamiento)),
            MusicBrainz_genero = mean(!is.na(genero)),
            MusicBrainz_pais = mean(!is.na(pais_artista)),
            Idioma = mean(!is.na(idioma)), .groups = "drop") |>
  bind_rows(summarise(metricas, origen_lista = "total", n = n(),
            ReccoBeats_rasgos = mean(!is.na(energy)), Deezer_ficha = mean(!is.na(deezer_id)),
            Deezer_BPM = mean(!is.na(bpm)), Deezer_fecha = mean(!is.na(anio_lanzamiento)),
            MusicBrainz_genero = mean(!is.na(genero)), MusicBrainz_pais = mean(!is.na(pais_artista)),
            Idioma = mean(!is.na(idioma))))

write_csv(metricas, file.path(ruta_limpios, "canciones_metricas.csv"))
write_csv(completitud, file.path(ruta_result, "completitud_fuentes.csv"))
print(completitud)
