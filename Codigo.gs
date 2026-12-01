/**
 * Encuesta G08 — Música y estudio (EDAED, UNAL Medellín)
 * Recibe las respuestas de la página de la encuesta y las guarda en esta hoja de cálculo.
 *
 * Pestañas que crea solas:
 *   personas   → una fila por persona (respuestas anónimas, con su código G08-Pxx)
 *   canciones  → una fila por persona × canción (50 de Spotify o 30 declaradas)
 * Aparte, en la carpeta "Consentimientos G08" de Google Drive:
 *   consentimientos (hoja con código, nombre y enlace) + un PDF y un PNG de la firma por persona.
 *
 * Instalación: ver INSTRUCCIONES.md
 */

const GRUPO = "G08";
const CARPETA = "Consentimientos G08";

const COLS_PERSONAS = ["codigo", "fecha_envio", "fecha_extraccion", "encuestador", "reclutamiento",
  "universidad", "carrera", "area_carrera", "semestre", "horas_estudio", "promedio", "trabaja",
  "edad", "sexo", "estrato", "nivel_educativo", "nivel_educativo_padres", "ocupacion", "ingreso_hogar",
  "zona", "municipio", "municipio_otro", "comuna", "cuenta_spotify", "horas_musica",
  "musica_al_estudiar", "tipo_musica_estudio", "distrae_letra", "lugar_estudio",
  "origen_lista", "n_canciones", "n_megusta_total", "observaciones"];

const COLS_CANCIONES = ["codigo", "posicion", "spotify_id", "titulo", "artistas", "isrc", "anadido_en", "origen_lista"];

function doPost(e) {
  const lock = LockService.getScriptLock();
  lock.waitLock(30000);
  try {
    const d = JSON.parse(e.postData.contents);
    if (d.grupo !== GRUPO || !Array.isArray(d.canciones) || d.canciones.length < 30 || d.canciones.length > 50)
      throw new Error("Datos incompletos");
    if (!d.consentimiento || !d.consentimiento.nombre || !d.consentimiento.firma_png)
      throw new Error("Falta el consentimiento");

    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const personas = hoja_(ss, "personas", COLS_PERSONAS);
    const canciones = hoja_(ss, "canciones", COLS_CANCIONES);

    const n = personas.getLastRow();                     // la fila 1 es el encabezado
    const codigo = GRUPO + "-P" + String(n).padStart(2, "0");
    const ahora = Utilities.formatDate(new Date(), "America/Bogota", "yyyy-MM-dd HH:mm:ss");

    const r = d.respuestas || {};
    const fila = COLS_PERSONAS.map(c => ({
      codigo: codigo, fecha_envio: ahora, fecha_extraccion: d.fecha_extraccion,
      origen_lista: d.origen_lista, n_canciones: d.canciones.length, n_megusta_total: d.n_megusta_total
    }[c] ?? (r[c] ?? "")));
    personas.appendRow(fila);

    const filas = d.canciones.map(c => [codigo, c.posicion, c.id, c.titulo, c.artistas, c.isrc, c.anadido_en, d.origen_lista]);
    canciones.getRange(canciones.getLastRow() + 1, 1, filas.length, COLS_CANCIONES.length).setValues(filas);

    try { guardarConsentimiento_(codigo, d.consentimiento, ahora); }
    catch (errC) { hoja_(ss, "errores", ["fecha", "codigo", "error"]).appendRow([ahora, codigo, "Consentimiento: " + errC]); }

    return json_({ ok: true, codigo: codigo });
  } catch (err) {
    return json_({ ok: false, error: String(err.message || err) });
  } finally {
    lock.releaseLock();
  }
}

/* Permite abrir la URL en el navegador para comprobar que está publicada. */
function doGet() {
  return json_({ ok: true, mensaje: "La encuesta G08 está recibiendo respuestas." });
}

function guardarConsentimiento_(codigo, c, fecha) {
  const carpeta = carpeta_();
  const png = Utilities.newBlob(Utilities.base64Decode(c.firma_png.split(",")[1]), "image/png", codigo + "_firma.png");
  carpeta.createFile(png);

  const html = `<html><body style="font-family:Arial;font-size:12pt;line-height:1.5">
    <h2 style="text-align:center">Consentimiento informado — Encuesta ${GRUPO}</h2>
    <p>Trabajo académico del curso Estadística Descriptiva y Análisis Exploratorio de Datos,
    Universidad Nacional de Colombia, sede Medellín.</p>
    <p>La persona declaró ser mayor de 18 años, leyó la información del estudio y aceptó participar.
    Sus respuestas se guardan con el código <b>${codigo}</b>, separadas de este documento,
    y se tratan según la Ley 1581 de 2012.</p>
    <p><b>Nombre:</b> ${escapar_(c.nombre)}<br><b>Fecha:</b> ${fecha}</p>
    <p><b>Firma:</b><br><img src="${c.firma_png}" style="width:320px;border:1px solid #999"></p>
    </body></html>`;
  const pdf = Utilities.newBlob(html, "text/html", codigo + ".html").getAs("application/pdf").setName(codigo + "_consentimiento.pdf");
  const archivo = carpeta.createFile(pdf);

  const hojaC = hoja_(libroConsentimientos_(carpeta), "consentimientos", ["codigo", "nombre", "fecha", "pdf"]);
  hojaC.appendRow([codigo, c.nombre, fecha, archivo.getUrl()]);
}

function hoja_(ss, nombre, cols) {
  let h = ss.getSheetByName(nombre);
  if (!h) { h = ss.insertSheet(nombre); h.appendRow(cols); h.setFrozenRows(1); }
  return h;
}

function carpeta_() {
  const it = DriveApp.getFoldersByName(CARPETA);
  return it.hasNext() ? it.next() : DriveApp.createFolder(CARPETA);
}

function libroConsentimientos_(carpeta) {
  const props = PropertiesService.getScriptProperties();
  const id = props.getProperty("LIBRO_CONSENTIMIENTOS");
  if (id) return SpreadsheetApp.openById(id);
  const ss = SpreadsheetApp.create("Consentimientos G08 (nombres — no compartir)");
  DriveApp.getFileById(ss.getId()).moveTo(carpeta);
  props.setProperty("LIBRO_CONSENTIMIENTOS", ss.getId());
  return ss;
}

function escapar_(s) {
  return String(s).replace(/[&<>"']/g, ch => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[ch]));
}

function json_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

/* Ejecútela una vez desde el editor para dar permisos y crear las pestañas. */
function prueba() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  hoja_(ss, "personas", COLS_PERSONAS);
  hoja_(ss, "canciones", COLS_CANCIONES);
  carpeta_();
  Logger.log("Listo: pestañas y carpeta creadas.");
}
