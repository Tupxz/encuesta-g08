# ============================================================
# 02_descargar_apis.R — consulta ReccoBeats, Deezer y MusicBrainz y guarda
# cada respuesta CRUDA en datos/raw/ (JSON). Es el único guion que usa internet.
# Si un archivo ya existe, no se vuelve a pedir (se puede correr varias veces).
# Los JSON crudos no se editan nunca.
# ============================================================
source(here::here("R", "00_configuracion.R"))
library(httr2)

canciones <- read_csv(file.path(ruta_limpios, "canciones_lista.csv"), show_col_types = FALSE)
agente <- "EDAED-G08/1.0 (https://github.com/Tupxz/encuesta-g08)"

# Guarda el cuerpo de la respuesta tal como llega (sin parsear)
guardar_crudo <- function(resp, archivo) {
  writeLines(resp_body_string(resp), archivo, useBytes = TRUE)
}
pedir <- function(url, tasa) {
  request(url) |>
    req_user_agent(agente) |>
    req_throttle(rate = tasa) |>                       # pausa entre llamadas
    req_retry(max_tries = 4, backoff = ~ 5) |>
    req_error(is_error = \(r) FALSE) |>                # los 404 también se guardan
    req_perform()
}
nombre_seguro <- function(x) str_replace_all(x, "[^A-Za-z0-9_-]", "_")

# ---- 1. ReccoBeats: rasgos de audio por ID de Spotify (lotes de 40) ----------
ids <- canciones |> filter(!is.na(spotify_id)) |> distinct(spotify_id) |> pull()
lotes <- split(ids, ceiling(seq_along(ids) / 40))
dir.create(file.path(ruta_raw, "reccobeats"), showWarnings = FALSE)
for (i in seq_along(lotes)) {
  archivo <- file.path(ruta_raw, "reccobeats", sprintf("lote_%03d.json", i))
  if (file.exists(archivo)) next
  url <- paste0("https://api.reccobeats.com/v1/audio-features?ids=",
                paste(lotes[[i]], collapse = ","))
  guardar_crudo(pedir(url, tasa = 2), archivo)
}
# Lista de qué IDs se pidieron en cada lote (para reconstruir sin internet)
write_csv(tibble(lote = rep(seq_along(lotes), lengths(lotes)), spotify_id = unlist(lotes)),
          file.path(ruta_raw, "reccobeats", "lotes_ids.csv"))

# ---- 2. Deezer: por ISRC (listas de Spotify) o por búsqueda (declaradas) ------
dir.create(file.path(ruta_raw, "deezer"), showWarnings = FALSE)
# 2a. Canciones con ISRC
isrcs <- canciones |> filter(!is.na(isrc)) |> distinct(isrc) |> pull()
for (x in isrcs) {
  archivo <- file.path(ruta_raw, "deezer", paste0("isrc_", nombre_seguro(x), ".json"))
  if (file.exists(archivo)) next
  guardar_crudo(pedir(paste0("https://api.deezer.com/track/isrc:", x), tasa = 8), archivo)
}
# 2b. Canciones declaradas (sin ISRC): búsqueda por título y artista
declaradas <- canciones |> filter(is.na(isrc)) |> distinct(titulo, artista_principal) |>
  mutate(clave = nombre_seguro(paste(titulo, artista_principal, sep = "__")))
for (k in seq_len(nrow(declaradas))) {
  d <- declaradas[k, ]
  archivo <- file.path(ruta_raw, "deezer", paste0("buscar_", d$clave, ".json"))
  if (!file.exists(archivo)) {
    q <- sprintf('artist:"%s" track:"%s"', d$artista_principal, d$titulo)
    url <- paste0("https://api.deezer.com/search?limit=1&q=", URLencode(q, reserved = TRUE))
    guardar_crudo(pedir(url, tasa = 8), archivo)
  }
  # La búsqueda no trae BPM ni fecha: se pide la ficha completa del primer resultado
  res <- fromJSON(archivo)
  if (length(res$data) && NROW(res$data) > 0) {
    id <- res$data$id[1]
    ficha <- file.path(ruta_raw, "deezer", paste0("track_", id, ".json"))
    if (!file.exists(ficha))
      guardar_crudo(pedir(paste0("https://api.deezer.com/track/", id), tasa = 8), ficha)
  }
}
write_csv(declaradas, file.path(ruta_raw, "deezer", "claves_declaradas.csv"))

# ---- 3. MusicBrainz: país y etiquetas (géneros) del artista principal ---------
# MusicBrainz pide como máximo 1 consulta por segundo y un User-Agent que identifique la app.
dir.create(file.path(ruta_raw, "musicbrainz"), showWarnings = FALSE)
artistas <- canciones |> distinct(artista_principal) |>
  mutate(clave = nombre_seguro(artista_principal))
for (k in seq_len(nrow(artistas))) {
  a <- artistas[k, ]
  archivo <- file.path(ruta_raw, "musicbrainz", paste0("artista_", a$clave, ".json"))
  if (file.exists(archivo)) next
  q <- sprintf('artist:"%s"', str_replace_all(a$artista_principal, '"', ""))
  url <- paste0("https://musicbrainz.org/ws/2/artist?fmt=json&limit=3&query=",
                URLencode(q, reserved = TRUE))
  guardar_crudo(pedir(url, tasa = 0.9), archivo)
}
write_csv(artistas, file.path(ruta_raw, "musicbrainz", "claves_artistas.csv"))
message("Listo: respuestas crudas en datos/raw/")
