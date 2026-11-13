---
name: sojasa-correos-outlook
description: Crea en Outlook web los borradores de los correos de respuesta a tickets de Sojasa (Centro de la Columna Vertebral) usando la plantilla "Plantilla SOJASA", con el ID SD en el asunto y SIN enviarlos. Úsala cuando Martin pegue los correos con sus IDs (RF…|SD… o IM…|SD…) y pida dejarlos en borradores para programar el envío.
---

# Borradores de correo en Outlook desde "Plantilla SOJASA"

Martin pega los correos de respuesta a los tickets ya redactados (ver skill `sojasa-entregables`)
y pide que los deje en **Borradores** de su Outlook. Él los revisa y **programa el envío**.

## Reglas que no se rompen

- **Enviar solo cuando Martin lo pida expresamente** (20/10/2026: "envíalos"). Si no lo dijo, los correos se quedan en Borradores.
- **Etiqueta de confidencialidad: "Externos".** Outlook exige una etiqueta al enviar (Confidencial TOP, Confidencial,
  Interna, Pública, Externos); como el correo va a un cliente externo, Martin pidió **Externos**, nunca Confidencial.
  Se aplica desde el botón "Apply a sensitivity tag" de la barra del compose antes de pulsar Enviar (el cuadro que sale
  al enviar sin etiqueta no responde al Enter ni al clic por script).

- **Al crear borradores, NUNCA enviar** (el envío es aparte y solo a petición; ver "Enviar los borradores").
  No hacer clic en "Send"/"Enviar" (está junto al asunto). No presionar Ctrl/Cmd+Enter.
  Todo se hace con los helpers de JavaScript (`scripts/outlook_helpers.js`), que nunca tocan ese botón.
- **No poner destinatarios.** La plantilla ya trae Para (sist.mex@…) y los 7 CC.
- **El asunto lleva el ID SD del cliente.** Los IDs que empiezan con **RF** o **IM** son internos y
  **jamás** van en el correo (ni en el asunto ni en el cuerpo).
- **No iniciar sesión.** Martin ya tiene Outlook abierto y con sesión. Si pide credenciales, se detiene y se le avisa.
- **No recargar la página ni navegar** hasta que el último borrador se haya autoguardado (ver paso 5).
  El 06/10/2026, recargar demasiado pronto dejó un borrador vacío "(No subject)".

## Entrada

Bloques como estos, uno por correo (Martin los pega tal cual; puede haber 20 o más):

```
RF0001615152 | SD0005734230
1. Correo al cliente
Para: Carlos Eduardo Hernández Nava — sist2.mex@centrodelacolumnavertebral.com.mx
Asunto: Respuesta a reporte — Bot agenda a paciente existente cita de primera vez (ID YwqkyrJRQgCQ-8yLL9J3sQ)
Buen día Carlos Eduardo,
…
Quedo al pendiente de cualquier duda.
Saludos cordiales,
```

"Para:" y "Asunto:" pueden venir en la misma línea (separados por un U+2028). Las viñetas vienen como `* `,
las listas como `1. `, y las tablas como filas separadas por tabulador.

## Procedimiento

1. **Guardar lo pegado** en un archivo del scratchpad (p. ej. `pegado.txt`) y generar los lotes:
   ```bash
   python3 <carpeta de esta skill>/scripts/generar_correos.py pegado.txt salida
   ```
   Deja `salida/correos.json` y `salida/lote_01.js`, `lote_02.js`, … (4 correos por lote).
   Revisar los **avisos ⚠** que imprime. El script corrige solo lo mecánico y avisa lo demás:
   - **Corrige solo:** inserta el SD en el asunto, completa el cierre cortado y agrega "Saludos cordiales," si falta.
   - **Solo avisa:** "sale a producción con el siguiente despliegue" (¿ya está en producción?), cuerpos duplicados, otro SD dentro del asunto e IDs RF/IM en el cuerpo.

   Si hay un ID RF/IM en el cuerpo, quitarlo antes de seguir. Lo demás se crea tal cual y se reporta al final.
2. **Ubicar la pestaña de Outlook** en el navegador (panel del navegador integrado o Chrome, el que Martin indique).
   URL `https://outlook.office.com/mail/` o `https://outlook.cloud.microsoft/mail/`.
3. **Inyectar los helpers:** ejecutar el contenido completo de `scripts/outlook_helpers.js` con la herramienta
   de JavaScript en esa pestaña. Se pierden si la página se recarga; en ese caso, volver a inyectarlos.
4. **Crear los borradores por lotes.** Por cada `lote_NN.js`, hacer una llamada con su contenido seguido de
   `await __runQ()`:
   ```js
   window.__Q = [ {"subject": "...", "html": "..."}, ... ];   // contenido de lote_NN.js
   await __runQ()
   ```
   Cada correo hace esto:
   1. Abre la plantilla con Home → ▾ de New mail → Mail from template → Plantilla SOJASA.
   2. Escribe el asunto.
   3. Pega el cuerpo arriba de la firma y deja una sola línea en blanco antes de la firma.
   4. Regresa `subjectOk`/`bodyOk`. Ambos deben ser `true` y `beforeSig` debe ser "Saludos cordiales,".

   Al abrir el siguiente compose, Outlook guarda y minimiza el anterior. La herramienta de JS corta a los
   ~45 s: con más de 4 correos por llamada se corta. Si se corta, la cola sigue en `window.__Q`: revisar
   `window.__Q.length` y `window.__results`, y reanudar con `await __runQ()`.
5. **Autoguardado del último.** El último compose no se guarda al cambiar de compose (no hay siguiente).
   Esperar al menos 25 s (`await __sleep(25000)`) antes de cualquier navegación.
6. **Verificar en Borradores.** Abrir la carpeta Drafts haciendo clic en ella dentro de Outlook, sin recargar.
   Luego correr `await __listDrafts()` y comprobar:
   - cada SD aparece **una vez**;
   - el inicio de cada borrador es "Buen día …";
   - no hay borradores "(No subject)" de hoy.

   Si alguno quedó vacío, hay que llenarlo:
   1. Abrirlo con un clic sobre el borrador.
   2. Si los helpers se perdieron, reinyectarlos.
   3. Correr `await __fillDraft({subject, html})`, que acepta un borrador vacío de plantilla.
   4. Esperar el autoguardado.

   No tocar los borradores viejos de Martin.
7. **Reportar a Martin** en pocas líneas:
   - cuántos borradores quedaron y que no se envió nada;
   - los avisos del paso 1, por SD, con lo que se corrigió solo y lo que debe revisar él;
   - que las pestañas de redacción que quedan abajo en Outlook se limpian recargando la página.
     Los borradores se conservan.

## Enviar los borradores (solo si Martin lo pide)

Con `scripts/enviar_borrador.sh`, uno por uno, en una pestaña de Outlook abierta desde cmux en Borradores
(`viewport 1400 1000`; la lista es virtual, `scripts/buscar_fila.js` la recorre). Primero `revisar` para ver asunto,
destinatarios, adjuntos y cuerpo:

```bash
S=surface:N scripts/enviar_borrador.sh "Respuesta a reporte SD…" revisar   # no envía
S=surface:N scripts/enviar_borrador.sh "Respuesta a reporte SD…"           # Externos + Send + verifica
```

- No enviar si el cuerpo dice "Adjunto…" y no hay adjunto, ni el borrador viejo de un SD que ya tiene uno más
  reciente. Avisar a Martin.
- Al enviar, Outlook abre solo el siguiente borrador. El script confirma el asunto antes de pulsar Send.
- Comprobar después en Enviados (pestaña nueva en `…/mail/sentitems`).

## Problemas conocidos y solución

| Síntoma | Causa y solución |
|---|---|
| `no encontrado /^Mail from template$/` o `no abrió el menú` | El menú ▾ no abrió con `click()`. Abrirlo con un clic real (herramienta `computer`, botón ▾ a la derecha de "New mail") y volver a correr `__runQ()`; los helpers ya reintentan con `__realClick`. |
| `sin pestaña Home` / `sin botón ▾` | El ribbon tardó en cambiar de "Message" a "Home". Reintentar; los helpers ya esperan hasta 6 s. |
| No aparece "Apply a sensitivity tag" o el menú de etiquetas "no se ve" (21/10/2026) | La etiqueta ahora está en el encabezado del compose: `button[aria-label="Set your sensitivity"]` (escudo junto a la papelera). Su menú es `.fui-MenuList` con `[role=menuitemcheckbox]`; el texto trae un salto de línea al inicio, así que se busca con `textContent.includes("Externos")`. Al enviar con Externos, Outlook agrega por política el encabezado "Información Confidencial" arriba del saludo; no se puede quitar desde el compose. |
| La pestaña se queda en el sobre de carga en una URL `…/mail/compose/…` tras enviar varios (21/10/2026) | Cerrar esa pestaña (no envía nada; el borrador se conserva) y abrir otra nueva en `…/mail/drafts`. |
| `composes abiertos: asunto 2…` | Hay dos formularios de redacción visibles (p. ej. una ventana emergente). Cerrar el extra sin descartarlo o minimizarlo. |
| `el asunto ya tiene texto` | El compose activo no es uno nuevo. No se sobrescribe; abrir la plantilla de nuevo. |
| `bodyOk: false` | Comparar el texto del cuerpo con el esperado (`__checkBody`). Suele ser por caracteres raros en la entrada; corregir el texto y rehacer ese borrador. |
| Borrador "(No subject)" vacío | Se navegó o recargó antes del autoguardado. Ver paso 6. |
| La herramienta JS se cortó (timeout) | La cola sigue en `window.__Q`; reanudar con `await __runQ()`. |
| `performance` no muestra peticiones de guardado | El buffer de recursos se llena; no sirve para detectar el guardado. Usar `__listDrafts()`. |
| `no abrió el menú de New mail` con el Outlook nuevo (16/10/2026, navegador de cmux) | El desplegable es un botón aparte: `button[aria-label*="Expand to see more New"]`. Abrirlo con `cmux browser <surf> click --selector`, luego `button[role="menuitem"][aria-label="Mail from template"]` (su `innerText` sale vacío; buscar por `aria-label`/`textContent`), y la plantilla es un `li[role=option]` cuyo texto empieza con "Plantilla SOJASA" (trae "Opened 1 day ago" pegado). Con el compose abierto, llenar con `await __fillDraft(window.__Q[0])`. |
| La pestaña de Outlook se recarga sola cada pocos segundos (pantalla de carga con el sobre). Pasó el 16/10 y de nuevo el 19/10 con pestañas abiertas por Martin; una pestaña nueva abierta desde cmux siempre funcionó | Pasó el 16/10/2026 en cmux tras varias horas abierta. `reload` no lo arregla: abrir Outlook en una pestaña nueva del mismo navegador (`cmux browser open https://outlook.office.com/mail/`), que conserva la sesión, y trabajar ahí. |
| `menú no visible` repetido justo después de `cmux browser open` (20/10/2026, pestañas nuevas surface:90 y 91) | La pestaña todavía estaba cargando (la URL salta de `outlook.office.com` a `outlook.cloud.microsoft` y la captura muestra el sobre) aunque el DOM ya tenga el botón ▾. Esperar a que `document.readyState` sea `complete` y la URL ya sea `outlook.cloud.microsoft` (30–40 s), y volver a hacer clic en ▾: a la primera abre y aparece `Mail from template`. Si no, enfocar el botón (`b.focus()`) y pulsar Enter también lo abre. |
| `eval` de cmux y las funciones `async` | `cmux browser eval` no espera promesas: arrancar `__runQ()`/`__fillDraft()`/`__listDrafts()` guardando el resultado en `window.__x` (`.then(r=>window.__x=r)`) y sondear `window.__x` con otro `eval` cada pocos segundos. |

## Detalles de la página (para depurar)

- **Campos del compose:**
  - asunto: `input[aria-label="Subject"]` (placeholder "Add a subject");
  - cuerpo: `div[aria-label="Message body"][contenteditable=true]`;
  - la firma vive en `#Signature`, precedida por una línea vacía.
- **Texto del cuerpo:** Outlook pinta los párrafos como `<div>` con `<div><br></div>` entre ellos; el HTML de
  `generar_correos.py` sigue ese formato:
  - etiquetas iniciales en negrita ("Lo que ocurrió.", "Corrección aplicada.");
  - `<ul>`/`<ol>` para listas;
  - tablas con borde gris.
- **Autoguardado:** Outlook marca "Draft saved at h:mm AM" (precisión de minutos). La lista de Borradores muestra
  `[Draft] sist.mex <asunto> <hora> <inicio del cuerpo>`.
