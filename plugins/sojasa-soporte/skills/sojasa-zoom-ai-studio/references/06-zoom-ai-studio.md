<!-- Copia de docs/06-zoom-ai-studio.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/06-zoom-ai-studio.md y vuelve a correr el script. -->

# Zoom AI Studio: agentes virtuales (ZVA) de Sojasa

## Dónde está

- **Consola:** `https://alestra-mx.zoom.us/ai-studio/virtual-agent/agents`, en la **subcuenta SOJASA MEXICO SC**.
  Si la consola o los informes salen vacíos o con otros agentes, la sesión está en otra subcuenta (p. ej.
  "Axtel / Alestra"). Martin cambia de cuenta; Claude no inicia sesión.
- **Editor de un agente:** `/ai-studio/virtual-agent/unified/<agentId>`.
- **Respaldo en git:** el repo `sojasa-zcc` (`zva/chat/<agente>/`, `zva/voz/<agente>/`) guarda el export JSON de
  cada skill, la orientación (`guidance.md`) y un `info.md` con las versiones activas. Ver `02-repos.md`.

## Conceptos

- **Agente:** un bot por canal: WhatsApp primera vez, WhatsApp cliente existente, Facebook/Instagram, chat web
  (español e inglés), voz primera vez y voz cliente existente.
- **Habilidad (skill):** instrucciones + herramientas + una descripción de cuándo usarla (`triggerDesc`).
  El LLM elige la skill por esa descripción. **Las skills no se invocan entre sí.**
- **Herramienta (tool):** llamada HTTP a la API `db_sojasa` (host de producción
  `app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io`), con parámetros que el
  LLM llena o que se mapean a variables (p. ej. `global_system.Engagement.engagementId`, el teléfono del ANI,
  `global_custom.api.base_url_without_https`).
- **Orientación (guidance):** texto general del agente, aparte de las skills.
- **Borrador vs publicado:** todo cambio queda en borrador. El botón azul **"Publicar"** indica cambios pendientes;
  **"Publicado"** indica que no hay. El agente en vivo sigue con la versión anterior hasta publicar.
  **Publica Martin.** Una conversación que empezó antes de publicar sigue con la versión anterior.

## Reglas de Zoom que hay que respetar

1. **Una herramienta solo puede estar en una skill del agente.** Si dos skills la referencian, al guardar sale
   «El nombre "X" entra en conflicto con el nombre de la herramienta utilizada en la habilidad "Y"» y no guarda.
   Una skill vieja apagada pero aún **asignada** al agente sigue contando. Al crear una versión nueva, renombra
   sus herramientas con sufijo (`_v5`, `_wa4`…).
2. **Máximo 20 parámetros de entrada por herramienta.** Con 20 desaparece "Añadir parámetro". Para liberar uno:
   escribir el host directo en la URL y borrar el parámetro `url`.
3. **"Depurar" ejecuta la llamada real**: en herramientas de agendado crearía una cita. **No usarlo.**
4. **Prender/apagar skills y publicar lo hace Martin.** El clasificador de permisos de Claude bloquea el clic en el
   interruptor (lo trata como despliegue a producción). No buscar rodeos.
5. **Importar siempre crea una skill nueva** (pide Nombre; ignora el nombre interno del JSON). Patrón de reemplazo:
   1. importar con nombre nuevo (`…_v4`);
   2. verificar;
   3. Martin apaga la vieja y publica.
6. **Todo cambio hecho en Zoom se replica en el JSON de `sojasa-zcc` en el mismo turno** (y viceversa).
7. **Parámetros de herramientas:**
   - en **PATCH/PUT, Zoom descarta los parámetros en Query**: ponerlos en body (caso de `Change_Modality_7`, 23/09);
   - un parámetro **"path" cuyo `{marcador}` no está en la URL también se descarta** y no llega ni en el body. Así
     llegaba vacía la reagenda de voz de pacientes existentes (`reagendar_cita`, 26/10/2026). Para revisarlo en todo el
     repo: parámetros con `location == "path"` cuyo nombre no aparece en la URL. `scripts/parametros_ruta_a_body.py`
     arma la versión nueva de la skill con esos parámetros en el body y las herramientas con sufijo;
   - un parámetro **obligatorio** que el LLM no llena hace que Zoom responda **400 en 0 ms sin llamar a la API**;
   - si el LLM no tiene el dato, a veces lo **inventa** (p. ej. `site_id`).
   
   Los opcionales deben ser opcionales, y los datos que se conocen (teléfono, engagement), variables mapeadas.
8. **Al importar,** las referencias `#instructionId` (una skill que llama a otra) se rompen; las `#toolId` sobreviven.
9. **El `triggerDesc` de una skill de tipo flujo** (p. ej. Transferir a Humano) admite máximo 255 caracteres. Se edita así (27/10/2026): "Editar" en la fila abre el editor `hybrid-flow`; la descripción es un `div[class^=description--]` que no es editable, y el lápiz es el botón sin texto de su mismo contenedor. Abre "Editar habilidad" con un `textarea` (`maxLength` 255): `cmux browser fill --selector` y "Guardar". Verificar recargando. Función `z_trigger_flujo <agentId> <texto>` en `zoom_edit.sh`. Zoom tarda en cargar en el navegador de cmux: esperar a que haya `<tr>` antes de buscar.

## Estructura del JSON de una skill (export)

Claves de primer nivel:
`aiAgent`, `aiAgentVersionSkills`, `aiAgentVersionSkillRefs`, `aiAgentVersionSkillFewShots`,
`aiAgentVersionSkillFlowWidgets`, `toolId2Map`, `variableId2Map`, `externalVariableId2Map`, `flowId2ResourceMap`,
`assetId2Map`, `defaultLanguage`.

- `aiAgentVersionSkills[i]`:
  - `name`, `triggerDesc`, `enable`;
  - `instructions`: un **string JSON** con una **lista** de un objeto `{richText, rawText}`.
    - `rawText`: texto plano.
    - `richText`: otro string JSON con formato Quill (`{"ops":[…]}`).
- Las herramientas aparecen dentro de `richText.ops` como chips:
  ```json
  {"insert":{"slot-tool":{"name":"Client_History_wa4","id":"9d38a8f9-…","editable":true,"hasError":false,"placeholder":false,"needSetup":false}}}
  ```
- `toolId2Map[id].basicInfo`: `name`, `description`, `type: "EXTERNAL_HTTP_CALL"`, etc. Ahí están URL, método y parámetros.

**Al editar un JSON:** modifica `rawText` y SOLO el op de texto que contiene el ancla dentro de `richText`.
Nunca reescribas el richText entero: se pierden los chips que ligan las herramientas a la skill.
Verifica que el número de chips no cambie (`scripts/huella_skill.py` de la skill `sojasa-zoom-ai-studio`).

## Técnicas en el navegador (probadas)

Los helpers están en `plugins/sojasa-soporte/skills/sojasa-zoom-ai-studio/scripts/zoom_helpers.js`.

### Exportar

**Desde el 26/10/2026 (CSP):** menú "más" de la fila de la skill → "Exportar" con clic real; el navegador de cmux deja el
archivo en `~/Downloads/<skill>.json`. Moverlo a una carpeta propia en `/tmp` antes de leerlo (`python3 -I`) y guardarlo
en el repo en formato compacto. La captura con `__instalarCapturaExport()` ya no funciona.

Antes: menú "…" de la skill → Exportar. Para leer el JSON sin descargar archivos, instalar antes
`__instalarCapturaExport()`: intercepta `URL.createObjectURL` y `<a download>.click()` y deja el texto en
`window.__cap`. Comparar con el repo usando `__huellas(texto)` (página) y `huella_skill.py` (local).

### Editar instrucciones

1. Abrir "Editar habilidad".
2. `__tomarEditor()` toma el `.ql-editor` más grande; `__buscarLinea('texto')` ubica dónde insertar.
3. `__insertarDespues('prefijo de la línea', ['párrafo 1', 'párrafo 2'])` escribe con
   `execCommand('insertParagraph'|'insertText')`, que Quill registra.
4. `await __guardar()` hace clic por JS en **Guardar**: por coordenadas a veces no responde. Debe salir
   "Actualización correcta".
5. Recargar, reabrir y confirmar que el texto y el número de chips quedaron.
6. Replicar el cambio en el JSON del repo.

- El editor de una herramienta se abre con un **clic real** sobre su chip (`[data-tag="tool-blot-edit-button"]`);
  `element.click()` no lo abre.
- **Variable mapeada:** "Fuente de valor" = Configurar manualmente → "Establecer valor" = Variable mapeada →
  buscar en "Variable". Si el buscador acumula texto, borrar con Backspace.

**Desde el 26/10/2026 las instrucciones de una skill también son Lexical** (`.prism-TextEditor-contentEditable`, ya no
Quill), así que `__tomarEditor`/`__insertarDespues` no sirven. Lo que funcionó para **reemplazar una frase**:
1. La página tiene CSP: `cmux browser eval` corre en un mundo aislado (las variables persisten entre llamadas, pero no
   se pueden parchar funciones de la página; por eso la captura de "Exportar" ya no funciona). Para comparar con el repo,
   leer `innerText` del editor y compararlo con `rawText` normalizando espacios y cambiando los `#toolId{…}` por el
   nombre de la herramienta.
2. `cmux browser focus-webview`; seleccionar la frase con un `Range` sobre el nodo de texto (con el editor enfocado) y
   luego `cmux browser type --selector '#<id del editor>' --text "<frase nueva>"`: reemplaza la selección.
3. **Guardar** del diálogo (clic real). El chip de herramienta es `[data-lexical-decorator]` y se abre con clic real en
   su `[role=button]`.
4. **Descripción de un parámetro** (editor de la herramienta): `type` escribe al final del campo, no sobre la selección.
   Funciona el setter nativo de `value` + eventos `input`/`change`; verificar después de `blur`. Guardar la herramienta
   y luego la skill. Nunca "Depurar".
5. Los IDs temporales que se ponen a botones o editores deben borrarse antes de reasignarlos: con dos elementos con el
   mismo id, `click --selector` le pega al primero (el 26/10 abrió la v4 en lugar de la v3).

Funciones en `scripts/zoom_edit.sh` de la skill `sojasa-zoom-ai-studio` (`z_abrir_skill`, `z_reemplazar_instr`, `z_abrir_tool`,
`z_reemplazar_param`, `z_guardar_dialogo`, `z_aplicar_skill`, `z_abrir_orientacion`, `z_texto_orientacion`,
`z_aplicar_orientacion`) y, para el repo, `editar_skill_repo.py` (cambia `rawText`, solo los ops de texto de `richText` y
la descripción del parámetro, conservando el formato compacto del JSON).

**Importar (26/10/2026, con CSP):** `zoom_helpers.js` se carga con `cmux browser eval` y sus funciones quedan en el mundo
aislado. `window.__importText = <JSON como literal>` + `__soltarArchivo('X.json')` funcionó: el diálogo toma el nombre del
archivo y "Añadir" crea la skill **prendida**. Así se importó `Consultar_precios_ce` en Cliente_Existente; las variables
mapeadas (ANI, sucursal, URL) se conservaron.

### Editar la Orientación del agente (guidance) — 19/10/2026

La Orientación no es un editor Quill: es **Lexical** (`div.prism-TextEditor-contentEditable[contenteditable=true]`, un `<p
class="prism-TextEditor-paragraph">` por línea, texto Markdown literal con sus `**` y `- `). Se abre con "Editar" junto a
"Orientación del agente" en la página del agente (`/ai-studio/virtual-agent/unified/<agentId>`); al guardar aparece un
"Guardar" al pie del diálogo y no hay toast de confirmación: verificar recargando y reabriendo.

- `document.execCommand('insertParagraph'/'insertText')` **no inserta nada** en Lexical (devuelve `true` y no cambia el
  texto). Lo que funciona con el navegador de cmux: colocar el cursor por JS al final del `<p>` objetivo (Range al final del
  último nodo de texto + `focus()`), y luego teclas reales: `cmux browser <surf> press End`, `press Enter`,
  `type --text "<línea>"`.
- **Una inserción por selección:** después de teclear, Lexical conserva su propio cursor; si se vuelve a colocar la
  selección por JS y se teclea de nuevo, el texto cae donde quedó el cursor anterior (el 19/10 las tres líneas quedaron
  seguidas bajo "Ingreso a tratamiento…" aunque dos iban en otras secciones). Para varias inserciones, verificar cada una y
  recargar el diálogo entre ellas, o aceptar que queden juntas si el sentido lo permite.
- Para empezar una línea con viñeta sin disparar el atajo de lista de Markdown se tecleó "– " (guion largo); Zoom lo guardó
  como "- ". No hay toast: el diálogo se cierra solo al guardar.
- Al terminar, dejar el repo igual que Zoom (mismas líneas en el mismo lugar) y comparar con el volcado del editor.
- **Reemplazar frases (26/10/2026):** sirve la misma técnica que en las skills (Range + `type --selector`), con el editor
  del diálogo "Editar instrucciones del agente" marcado como `#ed_skill_tmp` (`z_abrir_orientacion`). Teclear así no
  dispara los atajos de Markdown: `**`, `- ` y `` ` `` quedan literales. `z_aplicar_orientacion` aplica una lista de pares,
  guarda y compara el volcado recargado contra el anterior.
- **Reemplazar un bloque de varias líneas (27/10/2026):** `lexical_bloque.js(inicio, fin)` selecciona desde `inicio` hasta
  el final de `fin` aunque abarque varios párrafos, y al teclear Lexical reemplaza todo el bloque por el texto nuevo.
  `z_reemplazar_bloque_or` lo aplica en la Orientación, guarda y verifica recargando. Así se quitaron los directorios
  de sucursales (24 líneas) de las orientaciones de chat.
- **Base de conocimiento (27/10/2026):** al abrir un artículo, el panel trae dos iconos sin texto junto a "Cerrar": lápiz
  (`aria-label="Edit Small"`) y bote (`aria-label="Trash"`, pide confirmar "Eliminar artículo"). "Añadir contenido" →
  "Nuevo artículo" abre Título (`placeholder=Pregunta`), Categoría y un editor TinyMCE en iframe
  (`iframe.tox-edit-area__iframe`): se llena con setter nativo y `contentDocument.body.innerHTML`, más un clic y una tecla
  real en el iframe. Así se reemplazó "Ubicaciones clinicas" (decía "Col. Florida"); respaldo en `sojasa-zcc/kb/`.

### Cuando Zoom no deja guardar (26/10/2026)

El diálogo se queda abierto y no hay toast. Leer el aviso en el diálogo o en `document.body.innerText`:
- **«El nombre "X" entra en conflicto con el nombre de la herramienta utilizada en la habilidad "Y"»:** una skill vieja
  apagada pero asignada usa el mismo nombre de herramienta. Renombrar la herramienta de la skill que se edita con sufijo
  (campo "Introduzca un nombre" del editor de la herramienta, setter nativo); los chips de las instrucciones toman el nombre
  nuevo solos. Así quedó `Consultar_precios_out2` en salientes. La otra salida es que Martin quite la skill vieja.
- **«Skill (X) is inactive or has been deleted»:** un chip de skill apunta a una skill apagada o borrada. Se cambia por
  texto seleccionando el chip (`Range.setStartBefore/setEndAfter` sobre el `[data-lexical-decorator]`) y tecleando el
  nombre de la skill vigente. Así se arreglaron `Historial_paciente` → `Historial_paciente_v2` (orientación de chat) y
  `Consultar_precios_promociones` → `_v2` (`agendar - confirmar_2.0` de salientes). El aviso "X contiene errores" de la
  página del agente desaparece.
- Guardar una herramienta sola no basta: si después falla el guardado de la skill, el cambio de la herramienta se pierde.

### Importar sin el selector de archivos de macOS

1. "Crear habilidad" → enlace "importar la habilidad". El enlace solo responde a clic real; el importador NO está
   en el menú "…" ni en "Añadir de la biblioteca".
2. Cargar el JSON en la página:
   - pequeño: `window.__importText = '…'`;
   - grande (~50 KB): gzip+base64 + `__cargarJsonGzipB64(b64, sha256)`, que verifica el sha256.
3. `await __soltarArchivo('Nombre.json')` dispara `dragenter`/`dragover`/`drop` en la zona punteada
   (`prism-FileUploader-dragContainer`, texto "suéltelo aquí").
4. Escribir el Nombre con clic real (triple_click + type) → "Añadir".
5. Verificar exportando y comparando huellas.
6. Avisar a Martin que apague la versión vieja y publique.

Automatizado el 27/10/2026 en `z_importar_skill <agentId> <json> <nombre>` (`zoom_edit.sh`): así se importó
`Ubicacion_clinicas_v2` en 8 agentes en una pasada. Si la pestaña se queda en blanco a media importación, la skill
puede haberse creado: abrir otra pestaña (`cmux browser <surf> tab new <url>`) y revisar antes de repetir
(`z_importar_skill` no la duplica si ya existe).

## Flujos de Zoom Contact Center (versión nueva de un flujo)

Los flujos (`CHAT-BOT-LIVECHAT`, `CHAT-AGENT-WHATSAPP-*`, `VOICE-AGENT-LOGIC-*`…) viven en Zoom Contact Center →
Flujos, no en AI Studio. El respaldo está en `sojasa-zcc/flows/<canal>/` y `flows/info.md`. Así se hizo la v24 de
`CHAT-AGENT-WHATSAPP-ALL` (15/10/2026) y la v7 de `CHAT-BOT-LIVECHAT` (16/10/2026):

1. **Armar el JSON con un script** a partir del export del repo (misma forma: `flowName`, `version`, `versionDesc`,
   `widgetsJson` como string JSON). Usar como plantilla nodos de un flujo **del mismo canal**:
   - el `routeToChannel` del nodo RouteTo cambia por canal (chat web 1, WhatsApp 13);
   - el texto del CollectInput va en `promptPlainText` en WhatsApp y en `promptText` (Quill) + `promtSMSText` en el
     chat web.
   
   IDs nuevos (uuid4) en nodos y transiciones. Validar que los nombres sean únicos y que cada `next` exista.
2. Copiar el archivo a `~/Downloads/<FLUJO>_vN.json`.
3. **Martin lo importa:** en la lista de flujos, menú "…" de la fila del flujo → **"Importar flujo"**. Crea una versión
   nueva en borrador del mismo flujo y conserva sus números y puntos de entrada. El botón "Importar" de arriba (junto a
   "Añadir flujo") crea un flujo aparte, sin números: no usarlo. El clasificador de permisos bloquea que Claude importe
   (lo trata como despliegue a producción).
4. Claude revisa en el lienzo que estén todos los widgets y sus conexiones. **Martin publica.**
5. Actualizar el JSON del repo y `flows/info.md`, y dar los comandos de commit.

**Exportar un flujo por API (24/11/2026, solo lectura):** `GET /v2/contact_center/flows/{flowId}/export?flow_version=<n>`
con el token S2S de `app-omnichannel-sojasa`. Sin `flow_version` responde 400. La versión publicada sale de
`GET /contact_center/flows` (`flow_versions[].flow_version_status == "published"`). Da el mismo JSON que "Exportar" de la
interfaz, con `scriptConnectors` de más. Sirve para refrescar el respaldo de `sojasa-zcc` (el de Mixcoac estaba en la
v18 y la publicada era la v20).

### Sandbox de voz (24/11/2026)

Para el plan de pacientes de 60 años o más. Detalle e IDs en `sojasa-zcc/flows/voice/sandbox/info.md`.
- **Asistentes:** `SBX_primera_vez_all_sites`, `SBX_primera_vez_all_sites_ENGLISH` y `SBX_Cliente_Existente`, creados
  con "Duplicar" en el menú "más" de la lista de agentes (pide nombre e idioma). Copia las habilidades con su estado.
  El mismo menú trae "Anular publicación" y "Eliminar": no tocarlos.
- **Flujos:** `SBX-VOICE-AGENT-LOGIC-FLOW` (copia de Mixcoac) y `-INGLES-FLOW`, armados con
  `sojasa-zcc/scripts/armar_sandbox_voz.py`:
  - el primer nodo fija por llamada `global_custom.api.base_url` y `api.base_url_without_https` con el host del sandbox;
    las herramientas de los asistentes toman la API de ahí. La excepción era `Ubicacion_sucursales_pv/_ce/_pven`
    (skill `Ubicacion_clinicas_v2`), con el host de producción escrito en la URL; en las copias `SBX_` se cambió al
    sandbox el 24/11/2026. La URL de una herramienta se cambia como la descripción de un parámetro: setter nativo de
    `value` en el `input` cuyo valor empieza con `https://`, luego "Guardar" del editor de la herramienta y de la skill
    (`chip.textContent`, no `innerText`, para encontrar el chip);
  - todas las colas van a `Q_SBX_VOZ_RECEPCION`, el horario es `SBX_BH` y el reparto manda el 100 % al asistente.
- **Número:** +52 55 9158 4804 (era de `BALANCEO_TEST`).
- **Cómo se trabaja:** el cambio se hace y se prueba en los `SBX_`. Ya probado, se pasa al asistente de producción como
  versión nueva de la skill, y Martin publica. En el sandbox sí hay llamadas de prueba: la API del sandbox está aislada
  desde el 24/11/2026 (formularios de pruebas, sin WhatsApp ni correo; ver `docs/repos/db_sojasa.md`).

Colas de mensajería (IDs que usan los RouteTo):

| Cola | queueId |
|---|---|
| `QUEUE_GENERAL` | `GmZKajR_RSGb_kgi9GtfFw` |
| `QUEUE_MSG_RECP_MIX` | `HoZDGMAGQHWo0y66qx7OVw` |
| `QUEUE_MSG_RECP_SAT` | `T-WIDN3gTwe2_VCkIWj-Wg` |
| `QUEUE_MSG_RECP_GDL` | `01g_hwRZR3SapxuaOx-nvA` |
| `QUEUE_MSG_RECP_MTY` | `uC_FBdzbRoS5APbVUM2SPg` |
| `QUEUE_MSG_RECP_PUE` | `PAebDn8kTKWVmGgoyMjHtA` |
| `QUEUE_MSG_RECP_QRO` | `eDt-8_ybRymcvp5WyhuX5w` |

Las colas `QUEUE_MSG_RECP_*` reciben también conversaciones del chat web (Eduardo transfirió una el 14/10).

## Video de las videoconsultas (Contact Center)

- **Desenfoque del fondo del paciente:** Centro de administración → Contact Center → Colas → cola de video
  (`VIDEO_QUEUE_<sede>_CLINICA_1..4`, 24 colas) → pestaña **Política** → «Fondo del consumidor → Activar automáticamente el
  desenfoque de fondo». Si dice «Uso de la configuración de la cuenta», hereda el valor de la cuenta (encendido); si se
  cambia en la cola, aparece «Modificado» y «Restablecer». El paciente puede activarlo o quitarlo durante la videollamada.
- **No confundir** con Preferencias → Cuenta → Participaciones de voz y vídeo → «Fondo virtual de vídeo»: ese es el fondo
  del **agente** (médico) y está apagado (RF0001628629, 13/11/2026).
- La API (`GET /contact_center/queues/{id}`) no trae esta opción; se lee en la interfaz (URL
  `…/cci/index/admin#/admin-queues/edit/<cc_queue_id>`, `cc_queue_id` sí viene en la API). Si la página se queda en
  «Cargando Contact Center…», no recargar en bucle: esperar a `document.readyState === "complete"`.

## Informes y API de Zoom (solo lectura)

Ver `05-diagnostico.md`. Puntos clave:
- `/virtual_agent/report/*` solo trae chats cerrados, unas 24 h después de iniciados.
- Si un ID no aparece en la API, buscarlo en la interfaz: Análisis e informes → Agentes virtuales → Informes →
  Detalles de conversación.

## Importar flujos como borrador por script (03/12/2026, plan 60+)

Martin pidió que Claude importara los 12 flujos de voz. Lo que funcionó (Centro de administración → Centro de contacto →
Flujos, subcuenta SOJASA MEXICO SC):

- Botón "…" de la fila: `button[aria-label="Más opciones para <flujo>"]` (los nombres se parten en dos renglones según el
  ancho; no buscar la fila por texto). Esperar a que la fila quede quieta y visible antes del clic real.
- El menú ("Administrar punto de entrada", "Importar flujo", "Eliminar") deja copias viejas en el DOM: usar la opción
  "Importar flujo" más cercana al botón. Nunca "Eliminar".
- El cuadro trae "Importar como borrador actual de un flujo existente" marcado (`[aria-checked]`) y el nombre del flujo
  en un input deshabilitado: verificar que sea el flujo correcto antes de cargar el archivo. Si ya hay un borrador,
  avisa que lo sobrescribe y archiva.
- Archivo: gzip+base64 → `DecompressionStream` en la página, comparar sha256, `DataTransfer` al `input[type=file]` y
  evento `change`. Luego "Importar" (el botón de abajo) y "Cancelar" para cerrar.
- Verificar por API: la versión nueva queda `draft` con la descripción puesta; exportarla y comparar nodos y
  transiciones contra el archivo.
- **Problemas:** el cuadro conserva el flujo de la importación anterior y la pestaña se cuelga ("loading") tras 3–4
  importaciones. Una pestaña nueva por importación (`cmux browser open …/cci/index/admin#/admin-studios`, filtrar,
  importar, `cmux close-surface`) funcionó siempre. Martin y el script no deben usar la misma pestaña a la vez.
