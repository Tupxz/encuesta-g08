# ============================================================
# 06_poster.R — arma poster/poster.html (90 × 120 cm) con las figuras de 05_analisis.R
# y con las cifras de resultados/cifras.csv, para que todo número del póster salga del código.
# Diseño: fondo blanco con cintas en verde, lima y menta (colores de Spotify) detrás de los recuadros; sin logos.
# PDF: abrir poster/poster.html en Chrome > Imprimir > Guardar como PDF
#      (márgenes: ninguno; activar "Gráficos de fondo").
# ============================================================
source(here::here("R", "00_configuracion.R"))
library(base64enc)

cif <- read_csv(file.path(ruta_result, "cifras.csv"), show_col_types = FALSE)
c_ <- function(nombre) cif$valor[cif$cifra == nombre]
n_ <- function(nombre, dec = 2) format(round(as.numeric(c_(nombre)), dec), decimal.mark = ",", nsmall = dec)
p_ <- function(nombre) paste0(round(100 * as.numeric(c_(nombre))), " %")
img <- function(archivo) paste0("data:image/png;base64,", base64encode(file.path(ruta_figs, archivo)))
qr  <- paste0("data:image/png;base64,", base64encode(here("poster", "qr_repositorio.png")))
dato <- function(etiqueta, valor, nota) sprintf(
  '<div class="dato"><div class="etq">%s</div><div class="num">%s</div><div class="nota">%s</div></div>', etiqueta, valor, nota)

source(here("poster", "textos_poster.R"), local = TRUE, encoding = "UTF-8")   # define la lista `tx`

figura <- function(archivo, titulo, frase) sprintf(
  '<figure><h3>%s</h3><img src="%s"><figcaption>%s</figcaption></figure>', titulo, img(archivo), frase)

# ---- Fondo decorativo (SVG generado en R) -------------------------------------
# Formas inspiradas en los resúmenes de fin de año: flor festoneada, anillos ondulados,
# cinta de franjas, destellos, escalera "pixelada" y puntos. Coordenadas en mm (900 × 1200).
f2 <- function(x) sprintf("%.1f", x)
ruta <- function(x, y, cerrar = FALSE) paste0("M", paste(f2(x), f2(y), sep = ",", collapse = " L"), if (cerrar) " Z" else "")
flor <- function(cx, cy, r, amp, petalos, relleno, borde = "none", grosor = 0) {
  t <- seq(0, 2 * pi, length.out = 400); rr <- r + amp * cos(petalos * t)
  sprintf('<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>', ruta(cx + rr * cos(t), cy + rr * sin(t), TRUE), relleno, borde, grosor)
}
anillos <- function(cx, cy, radios, amp, ondas, colores, grosor) {
  t <- seq(0, 2 * pi, length.out = 500)
  paste(map2_chr(radios, rep_len(colores, length(radios)), function(r, col) {
    rr <- r + amp * sin(ondas * t + r / 9)
    sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>', ruta(cx + rr * cos(t), cy + rr * sin(t), TRUE), col, grosor)
  }), collapse = "")
}
cinta <- function(y0, amp, periodo, fase, colores, ancho) {   # franjas paralelas que cruzan la página
  x <- seq(-20, 920, by = 4)
  paste(imap_chr(colores, function(col, k) {
    y <- y0 + (k - 1) * ancho + amp * sin(2 * pi * x / periodo + fase)
    sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round"/>', ruta(x, y), col, ancho + .6)
  }), collapse = "")
}
destello <- function(cx, cy, r, col) {   # estrella de 4 puntas con lados curvos
  sprintf('<path d="M%s,%s Q%s,%s %s,%s Q%s,%s %s,%s Q%s,%s %s,%s Q%s,%s %s,%s Z" fill="%s"/>',
          f2(cx), f2(cy - r), f2(cx), f2(cy), f2(cx + r), f2(cy), f2(cx), f2(cy), f2(cx), f2(cy + r),
          f2(cx), f2(cy), f2(cx - r), f2(cy), f2(cx), f2(cy), f2(cx), f2(cy - r), col)
}
escalera <- function(x0, y0, paso, n, col, grosor) {
  x <- x0 + paso * c(0, rep(seq_len(n), each = 2)); y <- y0 - paso * c(rep(0:(n - 1), each = 2), n)
  sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>', ruta(x[seq_along(y)], y), col, grosor)
}
puntos <- function(x0, y0, filas, cols, sep, r, col) {
  g <- expand.grid(i = 0:(cols - 1), j = 0:(filas - 1))
  paste(sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f2(x0 + g$i * sep), f2(y0 + g$j * sep), r, col), collapse = "")
}
fondo <- paste0('<svg class="fondo" viewBox="0 0 900 1200" preserveAspectRatio="none">',
  flor(800, 95, 130, 14, 12, "#CDF564", "#121212", 1.5),                       # flor grande arriba a la derecha
  anillos(800, 95, c(40, 58, 76), 4, 9, c("#1DB954", "#121212", "#1DB954"), 3),
  destello(660, 60, 22, "#1DB954"), destello(705, 175, 12, "#121212"),
  cinta(255, 26, 520, 0.6, c("#1DB954", "#CDF564", "#121212", "#A7E8BD"), 9),  # cinta bajo la franja de cifras
  escalera(18, 430, 9, 7, "#CDF564", 4),
  puntos(845, 380, 6, 5, 9, 1.8, "#1DB954"),
  cinta(640, 30, 610, 2.4, c("#A7E8BD", "#1DB954", "#CDF564"), 11),           # cinta por la mitad
  cinta(1062, 10, 300, 1, c("#1DB954", "#CDF564"), 5),                         # línea antes del pie
  anillos(60, 820, seq(30, 120, by = 18), 5, 7, c("#1DB954", "#CDF564", "#A7E8BD", "#121212"), 3.5),
  destello(880, 700, 18, "#CDF564"), destello(20, 1010, 14, "#121212"), destello(450, 1040, 16, "#1DB954"),
  escalera(760, 1000, 10, 9, "#1DB954", 4),
  flor(120, 1175, 95, 10, 10, "#1DB954"),                                       # flor verde abajo a la izquierda
  flor(860, 1180, 85, 9, 11, "#CDF564", "#121212", 1.5),
  puntos(270, 1080, 4, 14, 9, 1.6, "#121212"),
  '</svg>')

html <- sprintf('<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><title>Póster G08</title>
<style>
@page { size: 900mm 1200mm; margin: 0 }
* { box-sizing: border-box }
body { position: relative; margin: 0; width: 900mm; height: 1200mm; overflow: hidden; background: #FFFFFF; color: #121212;
       font-family: "Helvetica Neue", "Inter", Arial, sans-serif; font-size: 23pt; line-height: 1.3;
       -webkit-print-color-adjust: exact; print-color-adjust: exact }
.fondo { position: absolute; top: 0; left: 0; width: 900mm; height: 1200mm; z-index: 0 }
header, .datos, main, footer { position: relative; z-index: 1 }
header { height: 200mm; padding: 18mm 26mm 0 }
.pildora { display: inline-block; background: #121212; color: #CDF564; font-weight: 800; border-radius: 30mm;
           padding: 2.5mm 9mm; font-size: 21pt; letter-spacing: .04em }
.tema { color: #121212; font-weight: 800; font-size: 26pt; margin: 5mm 0 2mm }
h1 { font-size: 86pt; line-height: 1.02; margin: 0 0 6mm; font-weight: 900; letter-spacing: -.02em; max-width: 620mm }
h1 em { font-style: normal; background: #CDF564; padding: 0 4mm; border-radius: 4mm;
        -webkit-box-decoration-break: clone; box-decoration-break: clone }
.autores { font-size: 20pt; color: #333; max-width: 560mm; background: rgba(255,255,255,.85); border-radius: 4mm; padding: 2mm 4mm; margin-left: -4mm }
.datos { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10mm; padding: 0 22mm; height: 80mm }
.dato { background: #1DB954; color: #121212; border-radius: 8mm; padding: 5mm 9mm; border: 1.2mm solid #121212 }
.dato:nth-child(2) { background: #CDF564 } .dato:nth-child(3) { background: #121212; color: #fff } .dato:nth-child(4) { background: #A7E8BD }
.dato:nth-child(3) .num { color: #CDF564 }
.etq { font-weight: 800; font-size: 19pt } .num { font-size: 66pt; font-weight: 900; line-height: 1.05 }
.nota { font-size: 17pt; font-weight: 600 }
main { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 11mm; padding: 11mm 22mm 0; height: 780mm }
.col { display: flex; flex-direction: column; gap: 8mm }
section, figure { margin: 0; background: rgba(255,255,255,.78); border: 1mm solid #121212; border-radius: 8mm; padding: 8mm 9mm }
figure { background: rgba(255,255,255,.93) }
.col:first-child section { font-size: 25pt }
h2 { display: inline-block; font-size: 30pt; margin: 0 0 4mm; color: #121212; font-weight: 900;
     background: #1DB954; border-radius: 20mm; padding: 1mm 7mm }
h3 { font-size: 24pt; margin: 0 0 3mm; line-height: 1.12; font-weight: 900 }
figure img { width: 100%%; display: block; border-radius: 3mm }
figcaption { font-size: 20pt; margin-top: 3mm; padding: 2mm 4mm; border-left: 2mm solid #1DB954; background: #F3FBE0; border-radius: 0 3mm 3mm 0 }
ol, ul { margin: 0; padding-left: 8mm } li { margin-bottom: 1.6mm } li::marker { color: #1DB954; font-weight: 900 }
p { margin: 0 0 2.5mm }
.flujo { display: grid; gap: 2mm; font-size: 21pt }
.paso { background: #fff; border-radius: 4mm; padding: 3mm 5mm; border: .6mm solid #121212; border-left: 3mm solid #1DB954 }
.paso b { color: #0E7A36 }
.flecha { text-align: center; font-size: 17pt; line-height: 1; color: #121212 }
.chica { font-size: 18pt; color: #444 }
footer { display: grid; grid-template-columns: 1.2fr 1fr 1fr 1fr; gap: 11mm; padding: 10mm 22mm 0; height: 140mm }
footer section { font-size: 22pt; background: rgba(255,255,255,.84) }
footer .destacado { background: #CDF564 } footer .destacado h2 { background: #121212; color: #CDF564 }
footer .destacado li::marker { color: #121212 }
.qr { display: flex; gap: 5mm; align-items: center; font-size: 17pt; margin-top: 3mm }
.qr img { width: 40mm; height: 40mm; border-radius: 2mm; background: #fff; padding: 1.5mm; border: .6mm solid #121212 }
</style></head><body>
%s
<header>
  <span class="pildora">GRUPO G08 · EDAED 2026-2</span>
  <div class="tema">¿Cómo me caracteriza mi música preferida?</div>
  <h1>%s</h1>
  <div class="autores"><b>Jerónimo Martinez Giraldo · Joseph Tomas López Ramírez · Valeria Mariam Pérez Gil · Santiago Tupaz Ramírez</b><br>
  Estadística Descriptiva y Análisis Exploratorio de Datos (3006927) · Universidad Nacional de Colombia, sede Medellín</div>
</header>
<div class="datos">%s</div>
<main>
  <div class="col">
    <section><h2>Preguntas</h2>%s</section>
    <section><h2>Muestra</h2>%s</section>
    <section><h2>Datos y métodos</h2><div class="flujo">%s</div></section>
    <section><h2>Calidad de los datos</h2>%s</section>
  </div>
  <div class="col">%s%s%s</div>
  <div class="col">%s%s%s</div>
</main>
<footer>
  <section class="destacado"><h2>Hallazgos</h2>%s</section>
  <section><h2>Un caso que se sale</h2>%s</section>
  <section><h2>Limitaciones</h2>%s</section>
  <section><h2>Pregunta abierta</h2>%s<div class="qr"><img src="%s"><div>%s</div></div></section>
</footer>
</body></html>',
  fondo, tx$titulo, tx$datos,
  tx$preguntas, tx$muestra, tx$flujo, tx$calidad,
  figura("f1_generos_horas.png", tx$f1_titulo, tx$f1_frase),
  figura("f2_promedio_rasgos.png", tx$f2_titulo, tx$f2_frase),
  figura("f3_shannon_promedio.png", tx$f3_titulo, tx$f3_frase),
  figura("f4_pca.png", tx$f4_titulo, tx$f4_frase),
  figura("f5_spotify_vs_declarada.png", tx$f5_titulo, tx$f5_frase),
  figura("f6_icc_fiabilidad.png", tx$f6_titulo, tx$f6_frase),
  tx$hallazgos, tx$caso, tx$limitaciones, tx$pregunta_abierta, qr, tx$repo)

writeLines(html, here("poster", "poster.html"), useBytes = TRUE)
message("Póster escrito en poster/poster.html")
