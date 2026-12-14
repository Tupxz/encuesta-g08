# Textos del póster. Las cifras salen de resultados/cifras.csv con c_(), n_() y p_()
# (definidas en R/06_poster.R): si cambian los datos, cambian los números.
# Si un número cambia de signo o de tamaño, hay que revisar la frase.
miles <- function(nombre) format(round(as.numeric(c_(nombre)), -3), big.mark = ".", decimal.mark = ",")
tx <- list()

tx$titulo <- "Mejor promedio, música <em>un poco más instrumental</em>"

# Franja de cifras grandes
tx$datos <- paste0(
  dato("Estudiantes", c_("n_personas"), paste0(c_("n_spotify"), " Spotify · ", c_("n_declarada"), " declaradas")),
  dato("Canciones", format(as.numeric(c_("n_canciones")), big.mark = ".", decimal.mark = ","), "una fila por persona y canción"),
  dato("Promedio vs. instrumentalidad", n_("p2_rho_instr"), paste0("rho de Spearman · n = ", c_("p2_n"))),
  dato("Antigüedad mediana", paste0(n_("antig_declarada", 0), " vs. ", n_("antig_spotify", 0)), "años · declaradas vs. Spotify"))

tx$preguntas <- paste0(
  "<p><b>¿Qué música guarda quien estudia más y saca mejores notas?</b></p><ol>",
  "<li>¿Cambian los géneros con las horas de estudio?</li>",
  "<li>¿Mayor promedio, música más instrumental, con menos voz hablada o menos energía?</li>",
  "<li>¿La diversidad de géneros va con el promedio? ¿Cambia por área?</li>",
  "<li>¿Cambia algo entre quien trabaja y quien solo estudia?</li></ol>",
  "<p class='chica'>Registradas el 2 dic., antes de encuestar. El 8 dic. se amplió la población a todo el Valle de Aburrá.</p>")

tx$muestra <- paste0(
  "<p>", c_("n_personas"), " estudiantes de educación superior; ", c_("n_unal"), " de la UNAL (el máximo).</p>",
  "<p><b>Reclutamiento:</b> amigos, compañeros y familiares de los integrantes, con un enlace por encuestador.</p>",
  "<p><b>Sesgos:</b> ", c_("n_economia"), " estudian Economía o Administración, ", c_("n_estrato_3_5"),
  " son de estrato 3 a 5 y todos tienen entre ", c_("edad_min"), " y ", c_("edad_max"), " años.</p>")

tx$flujo <- paste0(
  "<div class='paso'><b>Encuesta web</b> con consentimiento → Google Sheets</div><div class='flecha'>▼</div>",
  "<div class='paso'><b>Lista:</b> 50 últimos \"Me gusta\" de Spotify (Exportify) o 30 favoritas escritas</div><div class='flecha'>▼</div>",
  "<div class='paso'><b>ReccoBeats:</b> rasgos de audio · <b>Deezer:</b> popularidad y fecha · <b>MusicBrainz:</b> género del artista · <b>Grupo:</b> idioma</div><div class='flecha'>▼</div>",
  "<div class='paso'><b>R + httr2:</b> JSON crudos → tabla canción → tabla persona</div><div class='flecha'>▼</div>",
  "<div class='paso'><b>Análisis por persona:</b> Spearman, cajas, ICC, componentes principales</div>")

tx$calidad <- paste0(
  "<ul><li>Rasgos de ReccoBeats: ", p_("pct_rasgos_spotify"), " de las canciones de Spotify; ninguna declarada.</li>",
  "<li>Deezer: ", p_("pct_deezer"), " · género en MusicBrainz: ", p_("pct_genero"), ". Lo que falta, falta.</li>",
  "<li>", c_("n_canciones_repetidas"), " canciones en dos o más listas.</li>",
  "<li>5 de 38 envíos excluidos; ", c_("n_sin_promedio"), " sin promedio.</li>",
  "<li>Horas atípicas: ", str_remove_all(c_("atipicos_horas"), "G08-"), ". Se conservan.</li></ul>")

tx$f1_titulo <- "1 · Las horas de estudio cambian poco los géneros"
tx$f1_frase <- paste0("Con 16 h o más hay menos pop (", p_("p1_pop_16"), " frente a ", p_("p1_pop_0_6"),
  ") y más reguetón (", p_("p1_reg_16"), "). Lo instrumental sube un poco con las horas (rho = ", n_("p1_rho_instr"), ").")

tx$f2_titulo <- "2 y 4 · Más promedio, más instrumental"
tx$f2_frase <- paste0("rho = ", n_("p2_rho_instr"), " (n = ", c_("p2_n"), "). Energía y voz hablada no se relacionan. ",
  "Solo ", c_("p4_n_trabaja"), " de quienes trabajan tienen rasgos: no alcanza para comparar.")

tx$f3_titulo <- "3 · Listas más diversas, promedios algo más altos"
tx$f3_frase <- paste0("rho = ", n_("p3_rho"), " (n = ", c_("p3_n"), "). Solo Economía tiene suficientes personas para mirarla aparte: ",
  n_("p3_rho_econ"), ".")

tx$f4_titulo <- "Suave o enérgica, alegre o instrumental"
tx$f4_frase <- paste0("Así se separan las listas (", p_("pca_var_pc1"), " y ", p_("pca_var_pc2"),
  " de la variación). Las horas de estudio no forman grupos.")

tx$f5_titulo <- "Lo que se recuerda no es lo que se guarda"
tx$f5_frase <- "Las listas declaradas son más viejas y más populares: la gente recuerda clásicos."

tx$f6_titulo <- "30 canciones bastan para describir a una persona"
tx$f6_frase <- paste0("Una canción dice poco (ICC máximo ", n_("icc_max"), "), pero la media de 30 es fiable en ",
  c_("n_fiab30_07"), " de 9 rasgos. Tempo y en vivo no.")

tx$hallazgos <- paste0("<ul>",
  "<li><b>Mejor promedio, lista más instrumental</b>: el único patrón moderado.</li>",
  "<li>Horas de estudio y diversidad: tendencias débiles.</li>",
  "<li>Si la lista es declarada o de Spotify pesa más que lo académico.</li>",
  "<li>Hipótesis: quien estudia con música instrumental termina guardándola.</li></ul>")

tx$caso <- paste0(
  "<p><b>", c_("caso_codigo"), "</b> (Arquitectura) estudia <b>", c_("caso_horas"), " h a la semana</b>, la que más, y además trabaja. ",
  "Su lista no es instrumental: trova latinoamericana (Silvio Rodríguez, Violeta Parra, Mercedes Sosa), rock clásico (Queen, Bowie) y boleros. ",
  "Es de las más viejas (", n_("caso_antig", 0), " años de antigüedad media; la mediana es ", n_("antig_mediana_todos", 0),
  ") y la ", c_("caso_rank_shannon"), ".ª más diversa.</p>")

tx$limitaciones <- paste0(
  "<ul><li>", c_("n_personas"), " personas, muestra por conveniencia.</li>",
  "<li>Rasgos de audio solo para ", c_("n_personas_rasgos"), " personas.</li>",
  "<li>ReccoBeats no es Spotify; el género es del artista.</li>",
  "<li>Semestre, carrera y edad pueden confundir.</li>",
  "<li>Algunos promedios se redondearon.</li></ul>")

tx$pregunta_abierta <- "<p>¿La música instrumental ayuda a estudiar, o quien estudia mucho la escucha más?</p>"
tx$repo <- "Repositorio del proyecto:<br>github.com/Tupxz/encuesta-g08"
