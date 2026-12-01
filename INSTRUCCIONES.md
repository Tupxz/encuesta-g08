# Encuesta G08 — cómo ponerla a funcionar

La encuesta tiene dos partes:

- `index.html`: la página que ve la gente (se abre con el QR). Lee el CSV de Exportify **en el celular de la persona**, se queda solo con las 50 canciones más recientes y envía todo.
- `Codigo.gs`: un script de Google que recibe las respuestas y las guarda en una hoja de cálculo de ustedes. Asigna solo el código G08-P01, G08-P02…

Tiempo total: unos 20 minutos, una sola vez.

## 1. Crear la hoja que recibe los datos

1. En Google Drive (ojalá con una cuenta que todo el grupo pueda ver), cree una hoja de cálculo nueva: **Encuesta G08 — respuestas**.
2. Menú **Extensiones → Apps Script**.
3. Borre lo que haya en el editor, pegue todo el contenido de `Codigo.gs` y guarde (ícono de disquete).
4. Arriba, en la lista de funciones, elija **prueba** y toque **Ejecutar**. Google pide permisos: acéptelos (dice "app no verificada" porque es suya; toque *Configuración avanzada → Ir a…*). Esto crea las pestañas `personas` y `canciones`, y la carpeta **Consentimientos G08** en su Drive.

## 2. Publicar el script como aplicación web

1. En Apps Script: **Implementar → Nueva implementación**.
2. En el engranaje elija **Aplicación web**.
3. *Ejecutar como*: **Yo**. *Quién tiene acceso*: **Cualquier usuario**.
4. **Implementar** y copie la URL que termina en `/exec`.
5. Ábrala en el navegador: debe decir `"La encuesta G08 está recibiendo respuestas."`.

Si después cambia el script: **Implementar → Administrar implementaciones → editar (lápiz) → Versión: nueva versión**. Así la URL no cambia.

## 3. Configurar la página

Abra `index.html` con un editor de texto (Positron sirve) y, al inicio del `<script>`, cambie:

```js
endpoint: "https://script.google.com/macros/s/…/exec",   // la URL del paso 2
encuestadores: {santiago: "Santiago Tupaz Ramírez", ana: "Ana …", juan: "Juan …"},
```

Cada integrante tiene su propio enlace, que termina en `?e=` más su clave: por ejemplo `https://SU-USUARIO.github.io/encuesta-g08/?e=santiago`. Las encuestas que entren por ese enlace quedan a nombre de ese encuestador (la persona encuestada no tiene que elegirlo). Si alguien entra sin `?e=`, la encuesta le pregunta al final quién lo invitó.

Mientras `endpoint` esté vacío, la página funciona en **modo de prueba**: no envía nada.

## 4. Publicar la página (gratis, sin anuncios)

Opción A — **GitHub Pages** (sirve también como el repositorio que pide el enunciado):
1. Cree un repositorio público, por ejemplo `encuesta-g08`, y suba `index.html`.
2. **Settings → Pages → Deploy from a branch → main / (root) → Save**.
3. En un minuto queda en `https://SU-USUARIO.github.io/encuesta-g08/`.

Opción B — **Netlify Drop**: entre a app.netlify.com/drop y arrastre la carpeta con `index.html`.

## 5. Código QR

Cada integrante saca **su propio QR** con su enlace (`…/?e=su-clave`): en Chrome, abra ese enlace → menú **Compartir → Crear código QR** → descargar.

## 6. Probar antes de encuestar (obligatorio)

1. Cada integrante responde la encuesta completa desde su celular, con su propio Exportify.
2. Revise que aparezcan las filas en `personas` y `canciones`, y el PDF de consentimiento en la carpeta.
3. Si el PDF sale sin la firma, la firma igual queda guardada como imagen PNG en la carpeta.
4. **Borre las filas de prueba** (en `personas`, `canciones` y en la hoja de consentimientos, y los archivos de prueba de la carpeta) antes de la primera encuesta real. Los integrantes no cuentan como encuestados.

## 7. Sacar los datos para R

En la hoja: **Archivo → Descargar → CSV** con la pestaña `personas` activa, y luego con `canciones`. Guárdelos en `trabajo_final_musica/datos/`. La hoja de consentimientos tiene nombres: **no la comparta ni la suba al repositorio**.

## Qué guarda cada cosa

| Dónde | Qué | ¿Tiene nombres? |
|---|---|---|
| Pestaña `personas` | Respuestas de cada persona, con código, fecha y encuestador (sirve para la bitácora) | No |
| Pestaña `canciones` | Posición, ID de Spotify, título, artistas, ISRC, fecha en que se añadió, origen | No |
| Carpeta *Consentimientos G08* | PDF y firma por persona, y una hoja con código y nombre | Sí: solo para el profesor |

Nota: la URL del script es pública; cualquiera que la tenga podría enviar datos. Revisen la hoja de vez en cuando y borren filas que no reconozcan (la pestaña `personas` trae el encuestador y la fecha).
